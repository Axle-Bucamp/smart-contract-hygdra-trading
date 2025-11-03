// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title VaultToken
 * @notice Token représentant la part d'un utilisateur dans un vault
 * @dev Implémente un mécanisme de dévaluation automatique en cas de problème
 * 
 * INNOVATION CLÉ: Le token peut être dévalué proportionnellement à la santé du vault
 * - Si le vault est en bonne santé: 1 vToken = 1 ETH de principal
 * - Si le vault est en difficulté: la valeur est ajustée proportionnellement
 * - Cela garantit que "tout le monde perd" plutôt que de créer un problème monétaire
 */
contract VaultToken is ERC20, ERC20Burnable, AccessControl, ReentrancyGuard {
    
    bytes32 public constant VAULT_ROLE = keccak256("VAULT_ROLE");
    bytes32 public constant DEVALUATION_ROLE = keccak256("DEVALUATION_ROLE");
    
    // Facteur de dévaluation (10000 = 100%, 5000 = 50%)
    uint256 public devaluationFactor = 10000;
    uint256 public constant MAX_DEVALUATION_FACTOR = 10000;
    
    // Historique des dévaluations pour transparence
    struct DevaluationEvent {
        uint256 timestamp;
        uint256 oldFactor;
        uint256 newFactor;
        string reason;
        uint256 totalSupplyAtTime;
    }
    
    DevaluationEvent[] public devaluationHistory;
    
    // Statistiques
    uint256 public totalMinted;
    uint256 public totalBurned;
    uint256 public totalDevaluations;
    
    // Events
    event TokenDevalued(
        uint256 indexed timestamp,
        uint256 oldFactor,
        uint256 newFactor,
        string reason
    );
    
    event TokenMinted(address indexed to, uint256 amount, uint256 principal);
    event TokenRedeemed(address indexed from, uint256 amount, uint256 value);
    
    constructor(
        string memory name,
        string memory symbol
    ) ERC20(name, symbol) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(DEVALUATION_ROLE, msg.sender);
    }
    
    /**
     * @notice Enregistre un vault autorisé à mint/burn
     */
    function registerVault(address vault) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _grantRole(VAULT_ROLE, vault);
    }
    
    /**
     * @notice Mint des tokens pour un utilisateur (appelé par le vault lors du dépôt)
     * @param to Adresse de l'utilisateur
     * @param amount Montant de tokens à créer (basé sur le principal)
     * @param principal Principal en ETH déposé
     */
    function mint(
        address to,
        uint256 amount,
        uint256 principal
    ) external onlyRole(VAULT_ROLE) {
        require(to != address(0), "Invalid address");
        require(amount > 0, "Invalid amount");
        
        _mint(to, amount);
        totalMinted += amount;
        
        emit TokenMinted(to, amount, principal);
    }
    
    /**
     * @notice Burn des tokens lors du retrait (appelé par le vault)
     * @param from Adresse de l'utilisateur
     * @param amount Montant à brûler
     * @param value Valeur en ETH retournée
     */
    function burnFrom(
        address from,
        uint256 amount,
        uint256 value
    ) public onlyRole(VAULT_ROLE) {
        _burn(from, amount);
        totalBurned += amount;
        
        emit TokenRedeemed(from, amount, value);
    }
    
    /**
     * @notice Dévalue le token en cas de problème dans le vault
     * @param newFactor Nouveau facteur de dévaluation (10000 = 100%)
     * @param reason Raison de la dévaluation (pour transparence)
     * 
     * @dev Cette fonction est CRITIQUE pour la sécurité du système
     * Elle permet de dévaluer proportionnellement tous les tokens
     * plutôt que de créer un problème de liquidité
     * 
     * Exemple: Si feePool ne peut couvrir que 50% des obligations,
     * on dévalue à 5000 (50%), donc tout le monde perd 50% proportionnellement
     */
    function devalue(
        uint256 newFactor,
        string calldata reason
    ) external onlyRole(DEVALUATION_ROLE) {
        require(newFactor <= MAX_DEVALUATION_FACTOR, "Invalid factor");
        require(newFactor < devaluationFactor, "Can only devalue, not revalue");
        
        uint256 oldFactor = devaluationFactor;
        devaluationFactor = newFactor;
        totalDevaluations++;
        
        // Enregistrer l'événement pour transparence
        devaluationHistory.push(DevaluationEvent({
            timestamp: block.timestamp,
            oldFactor: oldFactor,
            newFactor: newFactor,
            reason: reason,
            totalSupplyAtTime: totalSupply()
        }));
        
        emit TokenDevalued(block.timestamp, oldFactor, newFactor, reason);
    }
    
    /**
     * @notice Calcule la valeur réelle d'un montant de tokens
     * @param tokenAmount Montant de tokens
     * @return Valeur réelle en tenant compte de la dévaluation
     */
    function getRealValue(uint256 tokenAmount) public view returns (uint256) {
        return (tokenAmount * devaluationFactor) / MAX_DEVALUATION_FACTOR;
    }
    
    /**
     * @notice Obtient l'historique complet des dévaluations
     */
    function getDevaluationHistory() external view returns (DevaluationEvent[] memory) {
        return devaluationHistory;
    }
    
    /**
     * @notice Obtient le pourcentage de dévaluation actuel
     * @return Pourcentage (100 = 100%, 50 = 50%)
     */
    function getDevaluationPercentage() external view returns (uint256) {
        return (devaluationFactor * 100) / MAX_DEVALUATION_FACTOR;
    }
    
    /**
     * @notice Vérifie si le token a été dévalué
     */
    function isDevalued() external view returns (bool) {
        return devaluationFactor < MAX_DEVALUATION_FACTOR;
    }
    
    /**
     * @notice Obtient les statistiques du token
     */
    function getStats() external view returns (
        uint256 supply,
        uint256 minted,
        uint256 burned,
        uint256 devaluations,
        uint256 currentFactor
    ) {
        return (
            totalSupply(),
            totalMinted,
            totalBurned,
            totalDevaluations,
            devaluationFactor
        );
    }
}
