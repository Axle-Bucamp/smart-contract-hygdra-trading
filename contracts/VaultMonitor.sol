// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./VaultFactory.sol";
import "./FeeBasedVault.sol";

/**
 * @title VaultMonitor
 * @notice Moniteur pour traiter les paiements et surveiller la santé
 */
contract VaultMonitor {
    
    VaultFactory public factory;
    
    uint256 public constant PROCESSOR_REWARD = 0.001 ether;
    
    event PaymentsBatchProcessed(
        address indexed processor,
        uint256 vaultCount,
        uint256 userCount,
        uint256 reward
    );
    
    event HealthAlert(
        address indexed vault,
        uint256 coverageDays,
        string severity
    );
    
    constructor(address _factory) {
        require(_factory != address(0), "Invalid factory");
        factory = VaultFactory(_factory);
    }
    
    /**
     * @notice Traite tous les paiements dus
     */
    function processAllDuePayments() external {
        address[] memory vaults = factory.getAllVaults();
        uint256 totalProcessed = 0;
        
        for (uint256 i = 0; i < vaults.length; i++) {
            FeeBasedVault vault = FeeBasedVault(payable(vaults[i]));
            
            // Obtenir la liste des utilisateurs
            address[] memory users = vault.getUserList();
            
            // Traiter les paiements
            for (uint256 j = 0; j < users.length; j++) {
                uint256 pending = vault.getPendingPayment(users[j]);
                if (pending > 0) {
                    try vault.processDailyPayment(users[j]) {
                        totalProcessed++;
                    } catch {}
                }
            }
        }
        
        emit PaymentsBatchProcessed(
            msg.sender,
            vaults.length,
            totalProcessed,
            0 // Pas de reward pour l'instant
        );
    }
    
    /**
     * @notice Obtient la santé de tous les vaults
     */
    function getAllVaultHealth() external view returns (
        address[] memory vaults,
        bool[] memory isHealthy,
        uint256[] memory coverageDays,
        bool[] memory circuitBreakerTriggered
    ) {
        address[] memory allVaults = factory.getAllVaults();
        vaults = new address[](allVaults.length);
        isHealthy = new bool[](allVaults.length);
        coverageDays = new uint256[](allVaults.length);
        circuitBreakerTriggered = new bool[](allVaults.length);
        
        for (uint256 i = 0; i < allVaults.length; i++) {
            vaults[i] = allVaults[i];
            
            FeeBasedVault vault = FeeBasedVault(payable(allVaults[i]));
            
            (, , , uint256 _coverageDays, bool _isHealthy) = vault.getHealthMetrics();
            (
                ,
                ,
                ,
                ,
                ,
                ,
                ,
                bool _circuitBreakerTriggered
            ) = vault.getVaultStats();
            
            isHealthy[i] = _isHealthy;
            coverageDays[i] = _coverageDays;
            circuitBreakerTriggered[i] = _circuitBreakerTriggered;
        }
        
        return (vaults, isHealthy, coverageDays, circuitBreakerTriggered);
    }
    
    /**
     * @notice Vérifie la santé et émet des alertes
     */
    function checkHealthAndAlert() external {
        address[] memory vaults = factory.getAllVaults();
        
        for (uint256 i = 0; i < vaults.length; i++) {
            FeeBasedVault vault = FeeBasedVault(payable(vaults[i]));
            
            (, , , uint256 coverageDays, bool healthy) = vault.getHealthMetrics();
            
            if (!healthy) {
                string memory severity;
                if (coverageDays < 3) {
                    severity = "CRITICAL";
                } else if (coverageDays < 7) {
                    severity = "WARNING";
                } else {
                    severity = "INFO";
                }
                
                emit HealthAlert(vaults[i], coverageDays, severity);
            }
        }
    }
}
