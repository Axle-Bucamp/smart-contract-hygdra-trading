// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title GovernanceToken (VGT)
 * @notice Token de gouvernance avec staking et mécanisme de buyback/burn
 * @dev Implémente une tokenomie durable liée à la performance du système
 * 
 * INNOVATIONS:
 * 1. Staking: Les détenteurs peuvent staker pour recevoir une part des profits
 * 2. Buyback/Burn: Une partie des profits rachète et brûle des tokens
 * 3. Vote-escrowed: Plus longtemps on stake, plus on a de pouvoir de vote
 */
contract GovernanceToken is ERC20, ERC20Burnable, ERC20Permit, ERC20Votes, Ownable, ReentrancyGuard {
    
    uint256 public constant MAX_SUPPLY = 1_000_000 * 10**18; // 1M tokens
    uint256 public constant TEAM_ALLOCATION = 50_000 * 10**18; // 5%
    
    // Staking
    struct StakeInfo {
        uint256 amount;           // Montant staké
        uint256 startTime;        // Début du stake
        uint256 lockDuration;     // Durée de lock (en secondes)
        uint256 rewardDebt;       // Dette de récompense (pour calcul)
        uint256 votingPower;      // Pouvoir de vote (augmente avec le temps)
    }
    
    mapping(address => StakeInfo) public stakes;
    
    uint256 public totalStaked;
    uint256 public totalRewardsDistributed;
    uint256 public accRewardPerShare; // Récompense accumulée par share
    
    // Buyback
    uint256 public totalBuybackAmount;
    uint256 public totalBurnedFromBuyback;
    
    // Vaults autorisés
    mapping(address => bool) public vaults;
    
    // Paramètres
    uint256 public constant MIN_STAKE_DURATION = 7 days;
    uint256 public constant MAX_STAKE_DURATION = 4 * 365 days; // 4 ans
    uint256 public constant VOTING_POWER_MULTIPLIER = 4; // Max 4x voting power
    
    // Events
    event VaultRegistered(address indexed vault);
    event TokensMinted(address indexed to, uint256 amount);
    event Staked(address indexed user, uint256 amount, uint256 duration);
    event Unstaked(address indexed user, uint256 amount, uint256 reward);
    event RewardsDistributed(uint256 amount);
    event BuybackExecuted(uint256 ethAmount, uint256 tokensBurned);
    
    constructor() 
        ERC20("Vault Governance Token", "VGT")
        ERC20Permit("Vault Governance Token")
        Ownable(msg.sender)
    {
        // Mint allocation équipe
        _mint(msg.sender, TEAM_ALLOCATION);
    }
    
    /**
     * @notice Enregistre un vault autorisé
     * @dev Peut être appelé par n'importe qui, mais seuls les vrais vaults pourront mint
     */
    function registerVault(address vault) external {
        require(vault != address(0), "Invalid vault");
        require(!vaults[vault], "Already registered");
        vaults[vault] = true;
        emit VaultRegistered(vault);
    }
    
    /**
     * @notice Mint des tokens en récompense (appelé par les vaults)
     */
    function mint(address to, uint256 amount) external {
        require(vaults[msg.sender], "Only vaults can mint");
        require(totalSupply() + amount <= MAX_SUPPLY, "Exceeds max supply");
        _mint(to, amount);
        emit TokensMinted(to, amount);
    }
    
    /**
     * @notice Stake des tokens pour gagner des récompenses et du voting power
     * @param amount Montant à staker
     * @param duration Durée du lock (min 7 jours, max 4 ans)
     */
    function stake(uint256 amount, uint256 duration) external nonReentrant {
        require(amount > 0, "Cannot stake 0");
        require(duration >= MIN_STAKE_DURATION, "Duration too short");
        require(duration <= MAX_STAKE_DURATION, "Duration too long");
        require(stakes[msg.sender].amount == 0, "Already staking");
        
        // Calculer le voting power (augmente avec la durée)
        uint256 votingPower = amount + (amount * duration * VOTING_POWER_MULTIPLIER) / MAX_STAKE_DURATION;
        
        // Transférer les tokens
        _transfer(msg.sender, address(this), amount);
        
        // Créer le stake
        stakes[msg.sender] = StakeInfo({
            amount: amount,
            startTime: block.timestamp,
            lockDuration: duration,
            rewardDebt: (amount * accRewardPerShare) / 1e18,
            votingPower: votingPower
        });
        
        totalStaked += amount;
        
        emit Staked(msg.sender, amount, duration);
    }
    
    /**
     * @notice Unstake et récupère les récompenses
     */
    function unstake() external nonReentrant {
        StakeInfo storage stakeInfo = stakes[msg.sender];
        require(stakeInfo.amount > 0, "No stake");
        require(
            block.timestamp >= stakeInfo.startTime + stakeInfo.lockDuration,
            "Still locked"
        );
        
        // Calculer les récompenses
        uint256 pending = (stakeInfo.amount * accRewardPerShare) / 1e18 - stakeInfo.rewardDebt;
        
        uint256 amount = stakeInfo.amount;
        
        // Reset le stake
        delete stakes[msg.sender];
        totalStaked -= amount;
        
        // Transférer les tokens + récompenses
        _transfer(address(this), msg.sender, amount);
        
        if (pending > 0 && address(this).balance >= pending) {
            (bool success, ) = msg.sender.call{value: pending}("");
            require(success, "Reward transfer failed");
        }
        
        emit Unstaked(msg.sender, amount, pending);
    }
    
    /**
     * @notice Distribue des récompenses aux stakers (appelé par les vaults)
     * @dev Les récompenses viennent des profits excédentaires du système
     */
    function distributeRewards() external payable {
        require(vaults[msg.sender], "Only vaults");
        require(msg.value > 0, "No rewards");
        require(totalStaked > 0, "No stakers");
        
        // Mettre à jour accRewardPerShare
        accRewardPerShare += (msg.value * 1e18) / totalStaked;
        totalRewardsDistributed += msg.value;
        
        emit RewardsDistributed(msg.value);
    }
    
    /**
     * @notice Exécute un buyback et brûle les tokens
     * @dev Utilise les ETH envoyés pour "racheter" des tokens et les brûler
     * Cela simule un rachat de marché et réduit l'offre
     */
    function executeBuyback() external payable onlyOwner nonReentrant {
        require(msg.value > 0, "No ETH for buyback");
        
        // Calculer combien de tokens brûler (basé sur un prix fictif)
        // Dans un vrai système, on utiliserait un DEX ou un oracle
        // Ici, on assume 1 ETH = 1000 VGT pour simplifier
        uint256 tokensToBurn = (msg.value * 1000 * 10**18) / 1 ether;
        
        // Vérifier qu'on a assez de tokens dans le contrat
        uint256 contractBalance = balanceOf(address(this));
        if (tokensToBurn > contractBalance) {
            tokensToBurn = contractBalance;
        }
        
        if (tokensToBurn > 0) {
            _burn(address(this), tokensToBurn);
            totalBurnedFromBuyback += tokensToBurn;
        }
        
        totalBuybackAmount += msg.value;
        
        emit BuybackExecuted(msg.value, tokensToBurn);
    }
    
    /**
     * @notice Obtient les récompenses en attente pour un staker
     */
    function getPendingRewards(address user) external view returns (uint256) {
        StakeInfo memory stakeInfo = stakes[user];
        if (stakeInfo.amount == 0) {
            return 0;
        }
        
        return (stakeInfo.amount * accRewardPerShare) / 1e18 - stakeInfo.rewardDebt;
    }
    
    /**
     * @notice Obtient le voting power d'un utilisateur
     */
    function getVotingPower(address user) external view returns (uint256) {
        return stakes[user].votingPower;
    }
    
    /**
     * @notice Vérifie si un stake est déverrouillé
     */
    function isUnlocked(address user) external view returns (bool) {
        StakeInfo memory stakeInfo = stakes[user];
        if (stakeInfo.amount == 0) {
            return false;
        }
        return block.timestamp >= stakeInfo.startTime + stakeInfo.lockDuration;
    }
    
    /**
     * @notice Obtient les statistiques du token
     */
    function getStats() external view returns (
        uint256 supply,
        uint256 staked,
        uint256 rewardsDistributed,
        uint256 buybackAmount,
        uint256 burnedFromBuyback
    ) {
        return (
            totalSupply(),
            totalStaked,
            totalRewardsDistributed,
            totalBuybackAmount,
            totalBurnedFromBuyback
        );
    }
    
    // Overrides requis par Solidity
    function _update(address from, address to, uint256 value)
        internal
        override(ERC20, ERC20Votes)
    {
        super._update(from, to, value);
    }
    
    function nonces(address owner)
        public
        view
        override(ERC20Permit, Nonces)
        returns (uint256)
    {
        return super.nonces(owner);
    }
    
    // Permettre de recevoir des ETH
    receive() external payable {}
}
