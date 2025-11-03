// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "./VaultToken.sol";
import "./GovernanceToken.sol";

/**
 * @title FeeBasedVault - Version Améliorée
 * @notice Vault DeFi avec protection du principal et ROI via frais de trading
 * @dev Architecture à deux pools avec mécanismes de sécurité avancés
 * 
 * AMÉLIORATIONS CRITIQUES:
 * 1. Circuit Breaker automatique si coverageDays < 3
 * 2. Mécanisme de dévaluation du VaultToken en cas de crise
 * 3. Distribution proportionnelle en mode urgence
 * 4. Limites min/max sur les dépôts
 * 5. Système de preuve on-chain pour les trades
 * 6. Redistribution des profits excédentaires
 */
contract FeeBasedVault is ReentrancyGuard, Pausable, AccessControl {
    
    bytes32 public constant TRADER_ROLE = keccak256("TRADER_ROLE");
    bytes32 public constant EMERGENCY_ROLE = keccak256("EMERGENCY_ROLE");
    bytes32 public constant CIRCUIT_BREAKER_ROLE = keccak256("CIRCUIT_BREAKER_ROLE");
    
    // Configuration du vault
    struct VaultConfig {
        uint256 targetAPY;              // APY cible en basis points (500 = 5%)
        uint256 lockPeriodDays;         // Période de lock en jours
        uint256 deathDate;              // Date de terminaison du vault
        uint256 feePercentage;          // Pourcentage de frais (basis points)
        address traderWallet;           // Wallet du trader IA
        uint256 creationTime;
        bool isActive;
        uint256 minDeposit;             // Dépôt minimum
        uint256 maxDeposit;             // Dépôt maximum
        uint256 maxTotalDeposit;        // TVL maximum
    }
    
    // Contrat utilisateur
    struct UserContract {
        address user;
        uint256 principal;              // Principal déposé
        uint256 targetReturn;           // Retour cible (principal + ROI)
        uint256 dailyPayment;           // Paiement quotidien
        uint256 totalPaid;              // Total déjà payé
        uint256 lastPaymentTime;        // Dernier paiement
        uint256 creationTime;
        uint256 unlockTime;             // Date de déverrouillage
        bool isActive;
        bool reachedTarget;
        uint256 vaultTokens;            // Tokens vToken reçus
    }
    
    // Preuve de trade (pour transparence)
    struct TradeProof {
        uint256 timestamp;
        uint256 volume;
        uint256 tradeCount;
        uint256 feeAmount;
        bytes32 merkleRoot;             // Root du merkle tree des trades
        string ipfsHash;                // Hash IPFS des détails complets
    }
    
    VaultConfig public config;
    
    // Mappings
    mapping(address => UserContract) public userContracts;
    address[] public userAddresses;
    
    // Pools financiers
    uint256 public totalPrincipalLocked;
    uint256 public feePool;
    uint256 public totalFeesCollected;
    uint256 public totalPaymentsDistributed;
    
    // Trading
    uint256 public totalTradesProcessed;
    uint256 public lastFeeCollection;
    TradeProof[] public tradeProofs;
    
    // Tokens
    VaultToken public vaultToken;
    GovernanceToken public governanceToken;
    uint256 public govTokenRewardPerETH = 100 * 10**18; // 100 VGT par 1 ETH
    
    // Circuit Breaker
    uint256 public constant CRITICAL_COVERAGE_DAYS = 3;
    uint256 public constant WARNING_COVERAGE_DAYS = 7;
    bool public circuitBreakerTriggered;
    uint256 public circuitBreakerTime;
    
    // Statistiques de santé
    uint256 public lastHealthCheck;
    bool public isHealthy = true;
    
    // Events
    event UserContractCreated(
        address indexed user,
        uint256 principal,
        uint256 targetReturn,
        uint256 vaultTokens
    );
    event DailyPaymentProcessed(address indexed user, uint256 amount);
    event TradingFeeCollected(
        uint256 feeAmount,
        uint256 tradeVolume,
        uint256 tradeCount,
        bytes32 merkleRoot
    );
    event UserReachedTarget(address indexed user, uint256 totalPaid);
    event UserWithdrew(address indexed user, uint256 principal, uint256 remainingPayments);
    event CircuitBreakerTriggered(uint256 coverageDays, string reason);
    event EmergencyDistribution(uint256 totalDistributed, uint256 userCount);
    event VaultTokenDevalued(uint256 newFactor, string reason);
    event ExcessProfitsDistributed(uint256 amount);
    event HealthCheckPerformed(bool isHealthy, uint256 coverageDays);
    
    constructor(
        uint256 _targetAPY,
        uint256 _lockPeriodDays,
        uint256 _deathDateDays,
        uint256 _feePercentage,
        address _traderWallet,
        address _governanceToken,
        uint256 _minDeposit,
        uint256 _maxDeposit,
        uint256 _maxTotalDeposit,
        string memory _vaultTokenName,
        string memory _vaultTokenSymbol
    ) {
        require(_traderWallet != address(0), "Invalid trader");
        require(_governanceToken != address(0), "Invalid gov token");
        require(_targetAPY <= 5000, "APY too high (max 50%)");
        require(_feePercentage <= 500, "Fee too high (max 5%)");
        require(_minDeposit > 0, "Invalid min deposit");
        require(_maxDeposit >= _minDeposit, "Invalid max deposit");
        
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(TRADER_ROLE, _traderWallet);
        _grantRole(EMERGENCY_ROLE, msg.sender);
        _grantRole(CIRCUIT_BREAKER_ROLE, msg.sender);
        
        config = VaultConfig({
            targetAPY: _targetAPY,
            lockPeriodDays: _lockPeriodDays,
            deathDate: block.timestamp + (_deathDateDays * 1 days),
            feePercentage: _feePercentage,
            traderWallet: _traderWallet,
            creationTime: block.timestamp,
            isActive: true,
            minDeposit: _minDeposit,
            maxDeposit: _maxDeposit,
            maxTotalDeposit: _maxTotalDeposit
        });
        
        governanceToken = GovernanceToken(payable(_governanceToken));
        
        // Déployer le VaultToken
        vaultToken = new VaultToken(_vaultTokenName, _vaultTokenSymbol);
        vaultToken.registerVault(address(this));
        vaultToken.grantRole(vaultToken.DEVALUATION_ROLE(), address(this));
    }
    
    /**
     * @notice Vérifie la santé du vault avant chaque opération critique
     */
    modifier healthCheck() {
        _performHealthCheck();
        _;
    }
    
    /**
     * @notice Effectue un health check et déclenche le circuit breaker si nécessaire
     */
    function _performHealthCheck() internal {
        (, , , uint256 coverageDays, bool healthy) = getHealthMetrics();
        
        lastHealthCheck = block.timestamp;
        isHealthy = healthy;
        
        // Circuit Breaker automatique
        if (coverageDays < CRITICAL_COVERAGE_DAYS && !circuitBreakerTriggered) {
            circuitBreakerTriggered = true;
            circuitBreakerTime = block.timestamp;
            _pause();
            emit CircuitBreakerTriggered(coverageDays, "Coverage below critical threshold");
        }
        
        emit HealthCheckPerformed(healthy, coverageDays);
    }
    
    /**
     * @notice Crée un contrat utilisateur (dépôt)
     */
    function createUserContract() external payable nonReentrant whenNotPaused healthCheck {
        require(config.isActive, "Vault not active");
        require(block.timestamp < config.deathDate, "Vault expired");
        require(msg.value >= config.minDeposit, "Below min deposit");
        require(msg.value <= config.maxDeposit, "Above max deposit");
        require(
            totalPrincipalLocked + msg.value <= config.maxTotalDeposit,
            "Vault at capacity"
        );
        require(!userContracts[msg.sender].isActive, "Contract exists");
        
        // Calculer le retour cible
        uint256 lockSeconds = config.lockPeriodDays * 1 days;
        uint256 roi = (msg.value * config.targetAPY * config.lockPeriodDays) / (10000 * 365);
        uint256 targetReturn = msg.value + roi;
        uint256 dailyPayment = roi / config.lockPeriodDays;
        
        // Mint des vaultTokens (1:1 avec le principal)
        uint256 vaultTokenAmount = msg.value;
        vaultToken.mint(msg.sender, vaultTokenAmount, msg.value);
        
        // Créer le contrat utilisateur
        userContracts[msg.sender] = UserContract({
            user: msg.sender,
            principal: msg.value,
            targetReturn: targetReturn,
            dailyPayment: dailyPayment,
            totalPaid: 0,
            lastPaymentTime: block.timestamp,
            creationTime: block.timestamp,
            unlockTime: block.timestamp + lockSeconds,
            isActive: true,
            reachedTarget: false,
            vaultTokens: vaultTokenAmount
        });
        
        userAddresses.push(msg.sender);
        totalPrincipalLocked += msg.value;
        
        // Récompenser en governance tokens
        uint256 govReward = (msg.value * govTokenRewardPerETH) / 1 ether;
        if (govReward > 0) {
            try governanceToken.mint(msg.sender, govReward) {} catch {}
        }
        
        emit UserContractCreated(msg.sender, msg.value, targetReturn, vaultTokenAmount);
    }
    
    /**
     * @notice Le trader IA dépose des frais de trading
     * @param tradeVolume Volume total tradé
     * @param tradeCount Nombre de trades
     * @param merkleRoot Root du merkle tree des trades (pour preuve)
     * @param ipfsHash Hash IPFS des détails complets
     */
    function depositTradingFees(
        uint256 tradeVolume,
        uint256 tradeCount,
        bytes32 merkleRoot,
        string calldata ipfsHash
    ) external payable onlyRole(TRADER_ROLE) nonReentrant {
        require(msg.value > 0, "Must deposit fees");
        require(config.isActive, "Vault not active");
        require(merkleRoot != bytes32(0), "Invalid merkle root");
        
        // Vérifier que les frais correspondent au volume
        uint256 expectedFee = (tradeVolume * config.feePercentage) / 10000;
        require(msg.value >= expectedFee, "Insufficient fee");
        
        feePool += msg.value;
        totalFeesCollected += msg.value;
        totalTradesProcessed += tradeCount;
        lastFeeCollection = block.timestamp;
        
        // Enregistrer la preuve
        tradeProofs.push(TradeProof({
            timestamp: block.timestamp,
            volume: tradeVolume,
            tradeCount: tradeCount,
            feeAmount: msg.value,
            merkleRoot: merkleRoot,
            ipfsHash: ipfsHash
        }));
        
        emit TradingFeeCollected(msg.value, tradeVolume, tradeCount, merkleRoot);
        
        // Vérifier si on a des profits excédentaires à redistribuer
        _checkAndDistributeExcessProfits();
    }
    
    /**
     * @notice Traite le paiement quotidien pour un utilisateur
     */
    function processDailyPayment(address user) public nonReentrant whenNotPaused {
        UserContract storage uc = userContracts[user];
        require(uc.isActive, "Contract not active");
        require(!uc.reachedTarget, "Target reached");
        require(
            block.timestamp >= uc.lastPaymentTime + 1 days,
            "Payment not due"
        );
        
        // Calculer le paiement
        uint256 daysElapsed = (block.timestamp - uc.lastPaymentTime) / 1 days;
        uint256 paymentAmount = uc.dailyPayment * daysElapsed;
        
        // Limiter au montant restant
        uint256 remaining = uc.targetReturn - uc.totalPaid;
        if (paymentAmount > remaining) {
            paymentAmount = remaining;
        }
        
        // Vérifier le feePool
        require(feePool >= paymentAmount, "Insufficient fee pool");
        
        // Mettre à jour l'état
        feePool -= paymentAmount;
        uc.totalPaid += paymentAmount;
        uc.lastPaymentTime = block.timestamp;
        totalPaymentsDistributed += paymentAmount;
        
        // Vérifier si la cible est atteinte
        if (uc.totalPaid >= uc.targetReturn) {
            uc.reachedTarget = true;
            emit UserReachedTarget(user, uc.totalPaid);
        }
        
        // Transférer le paiement
        (bool success, ) = user.call{value: paymentAmount}("");
        require(success, "Payment failed");
        
        emit DailyPaymentProcessed(user, paymentAmount);
    }
    
    /**
     * @notice Traite les paiements pour plusieurs utilisateurs (batch)
     */
    function batchProcessPayments(address[] calldata users) external nonReentrant {
        for (uint256 i = 0; i < users.length; i++) {
            UserContract storage uc = userContracts[users[i]];
            
            // Skip si pas éligible
            if (!uc.isActive || 
                uc.reachedTarget || 
                block.timestamp < uc.lastPaymentTime + 1 days ||
                paused()) {
                continue;
            }
            
            // Essayer de traiter (ne pas fail tout le batch si un échoue)
            try this.processDailyPayment(users[i]) {} catch {}
        }
    }
    
    /**
     * @notice Retrait par l'utilisateur
     */
    function withdraw() external nonReentrant {
        UserContract storage uc = userContracts[msg.sender];
        require(uc.isActive, "No active contract");
        require(
            block.timestamp >= uc.unlockTime || uc.reachedTarget,
            "Cannot withdraw yet"
        );
        
        uint256 principalReturn = uc.principal;
        uint256 remainingPayments = 0;
        
        // Calculer les paiements restants
        if (!uc.reachedTarget) {
            remainingPayments = uc.targetReturn - uc.totalPaid;
            
            // Limiter à ce qui est disponible dans le feePool
            if (remainingPayments > feePool) {
                remainingPayments = feePool;
            }
            
            feePool -= remainingPayments;
        }
        
        // Brûler les vaultTokens
        vaultToken.burnFrom(msg.sender, uc.vaultTokens, principalReturn + remainingPayments);
        
        // Mettre à jour l'état
        totalPrincipalLocked -= principalReturn;
        uc.isActive = false;
        
        uint256 totalWithdrawal = principalReturn + remainingPayments;
        
        // Transférer
        (bool success, ) = msg.sender.call{value: totalWithdrawal}("");
        require(success, "Withdrawal failed");
        
        emit UserWithdrew(msg.sender, principalReturn, remainingPayments);
    }
    
    /**
     * @notice Vérifie et redistribue les profits excédentaires
     * @dev Si le feePool dépasse 150% des obligations, redistribuer l'excédent
     */
    function _checkAndDistributeExcessProfits() internal {
        (, , uint256 totalObligation, , ) = getHealthMetrics();
        
        if (totalObligation == 0) return;
        
        uint256 excessThreshold = (totalObligation * 150) / 100;
        
        if (feePool > excessThreshold) {
            uint256 excess = feePool - totalObligation;
            
            // 50% pour buyback VGT, 50% pour stakers VGT
            uint256 forBuyback = excess / 2;
            uint256 forStakers = excess - forBuyback;
            
            feePool -= excess;
            
            // Buyback
            if (forBuyback > 0) {
                try governanceToken.executeBuyback{value: forBuyback}() {} catch {}
            }
            
            // Stakers
            if (forStakers > 0) {
                try governanceToken.distributeRewards{value: forStakers}() {} catch {}
            }
            
            emit ExcessProfitsDistributed(excess);
        }
    }
    
    /**
     * @notice Distribution d'urgence proportionnelle
     * @dev En cas de crise, distribue le feePool proportionnellement à tous
     */
    function emergencyProportionalDistribution() 
        external 
        onlyRole(EMERGENCY_ROLE) 
        nonReentrant 
    {
        require(circuitBreakerTriggered, "Circuit breaker not triggered");
        
        (, , uint256 totalObligation, , ) = getHealthMetrics();
        
        if (totalObligation == 0 || feePool == 0) return;
        
        // Si le feePool ne peut pas couvrir toutes les obligations,
        // dévaluer le vaultToken proportionnellement
        if (feePool < totalObligation) {
            uint256 coverageRatio = (feePool * 10000) / totalObligation;
            vaultToken.devalue(coverageRatio, "Insufficient fee pool coverage");
            emit VaultTokenDevalued(coverageRatio, "Emergency distribution");
        }
        
        // Distribuer proportionnellement
        uint256 totalDistributed = 0;
        uint256 availablePool = feePool;
        
        for (uint256 i = 0; i < userAddresses.length; i++) {
            UserContract storage uc = userContracts[userAddresses[i]];
            
            if (!uc.isActive || uc.reachedTarget) continue;
            
            uint256 userObligation = uc.targetReturn - uc.totalPaid;
            uint256 userShare = (availablePool * userObligation) / totalObligation;
            
            if (userShare > 0 && feePool >= userShare) {
                feePool -= userShare;
                uc.totalPaid += userShare;
                totalDistributed += userShare;
                
                (bool success, ) = uc.user.call{value: userShare}("");
                if (success) {
                    emit DailyPaymentProcessed(uc.user, userShare);
                }
            }
        }
        
        emit EmergencyDistribution(totalDistributed, userAddresses.length);
    }
    
    /**
     * @notice Obtient les métriques de santé du vault
     */
    function getHealthMetrics() public view returns (
        uint256 feePoolBalance,
        uint256 dailyPaymentObligation,
        uint256 totalRemainingObligation,
        uint256 coverageDays,
        bool healthy
    ) {
        feePoolBalance = feePool;
        
        // Calculer les obligations
        for (uint256 i = 0; i < userAddresses.length; i++) {
            UserContract memory uc = userContracts[userAddresses[i]];
            if (uc.isActive && !uc.reachedTarget) {
                dailyPaymentObligation += uc.dailyPayment;
                totalRemainingObligation += (uc.targetReturn - uc.totalPaid);
            }
        }
        
        // Calculer la couverture
        if (dailyPaymentObligation > 0) {
            coverageDays = feePoolBalance / dailyPaymentObligation;
        }
        
        // Santé: au moins 7 jours de couverture
        healthy = coverageDays >= WARNING_COVERAGE_DAYS;
        
        return (
            feePoolBalance,
            dailyPaymentObligation,
            totalRemainingObligation,
            coverageDays,
            healthy
        );
    }
    
    /**
     * @notice Obtient le paiement en attente pour un utilisateur
     */
    function getPendingPayment(address user) external view returns (uint256) {
        UserContract memory uc = userContracts[user];
        if (!uc.isActive || uc.reachedTarget) {
            return 0;
        }
        
        if (block.timestamp < uc.lastPaymentTime + 1 days) {
            return 0;
        }
        
        uint256 daysElapsed = (block.timestamp - uc.lastPaymentTime) / 1 days;
        uint256 paymentAmount = uc.dailyPayment * daysElapsed;
        
        uint256 remaining = uc.targetReturn - uc.totalPaid;
        if (paymentAmount > remaining) {
            paymentAmount = remaining;
        }
        
        return paymentAmount;
    }
    
    /**
     * @notice Obtient les statistiques du vault
     */
    function getVaultStats() external view returns (
        uint256 _totalPrincipalLocked,
        uint256 _feePool,
        uint256 _totalFeesCollected,
        uint256 _totalPaymentsDistributed,
        uint256 _totalTradesProcessed,
        uint256 _activeUserCount,
        bool _isHealthy,
        bool _circuitBreakerTriggered
    ) {
        uint256 activeCount = 0;
        for (uint256 i = 0; i < userAddresses.length; i++) {
            if (userContracts[userAddresses[i]].isActive) {
                activeCount++;
            }
        }
        
        return (
            totalPrincipalLocked,
            feePool,
            totalFeesCollected,
            totalPaymentsDistributed,
            totalTradesProcessed,
            activeCount,
            isHealthy,
            circuitBreakerTriggered
        );
    }
    
    /**
     * @notice Obtient toutes les preuves de trade
     */
    function getTradeProofs() external view returns (TradeProof[] memory) {
        return tradeProofs;
    }
    
    /**
     * @notice Obtient la liste de tous les utilisateurs
     */
    function getUserList() external view returns (address[] memory) {
        return userAddresses;
    }
    
    /**
     * @notice Pause d'urgence
     */
    function emergencyPause() external onlyRole(EMERGENCY_ROLE) {
        _pause();
    }
    
    /**
     * @notice Unpause
     */
    function unpause() external onlyRole(EMERGENCY_ROLE) {
        _unpause();
    }
    
    /**
     * @notice Termine le vault après la death date
     */
    function terminateVault() external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(block.timestamp >= config.deathDate, "Death date not reached");
        
        // Vérifier que tous les utilisateurs ont été payés
        for (uint256 i = 0; i < userAddresses.length; i++) {
            UserContract memory uc = userContracts[userAddresses[i]];
            require(
                !uc.isActive || uc.reachedTarget,
                "Active contracts remain"
            );
        }
        
        config.isActive = false;
        uint256 remaining = address(this).balance;
        
        if (remaining > 0) {
            (bool success, ) = msg.sender.call{value: remaining}("");
            require(success, "Transfer failed");
        }
    }
    
    receive() external payable {}
}
