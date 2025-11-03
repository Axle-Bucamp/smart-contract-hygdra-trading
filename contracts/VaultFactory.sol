// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FeeBasedVault.sol";
import "./GovernanceToken.sol";

/**
 * @title VaultFactory
 * @notice Factory pour créer et gérer les vaults
 * @dev Permet la découverte décentralisée des vaults
 */
contract VaultFactory {
    
    // Registry de tous les vaults créés
    address[] public allVaults;
    mapping(address => bool) public isVault;
    
    // Vaults par stratégie
    mapping(uint256 => address[]) public vaultsByStrategy;
    
    // Vaults par trader
    mapping(address => address[]) public vaultsByTrader;
    
    // Governance token
    GovernanceToken public immutable governanceToken;
    
    // Compteur pour noms uniques
    uint256 public vaultCounter;
    
    // Events
    event VaultCreated(
        address indexed vault,
        address indexed creator,
        address indexed trader,
        uint256 strategyId,
        uint256 targetAPY,
        uint256 lockPeriodDays,
        string name
    );
    
    constructor(address _governanceToken) {
        require(_governanceToken != address(0), "Invalid gov token");
        governanceToken = GovernanceToken(payable(_governanceToken));
    }
    
    /**
     * @notice Crée un nouveau vault
     */
    function createVault(
        uint256 targetAPY,
        uint256 lockPeriodDays,
        uint256 deathDateDays,
        uint256 feePercentage,
        address traderWallet,
        uint256 strategyId,
        uint256 minDeposit,
        uint256 maxDeposit,
        uint256 maxTotalDeposit,
        string calldata strategyName
    ) external returns (address vaultAddress) {
        require(traderWallet != address(0), "Invalid trader");
        
        vaultCounter++;
        
        // Créer les noms de tokens
        string memory vaultTokenName = string(abi.encodePacked("Vault Token ", _uint2str(vaultCounter)));
        string memory vaultTokenSymbol = string(abi.encodePacked("vToken", _uint2str(vaultCounter)));
        
        // Déployer le vault
        FeeBasedVault vault = new FeeBasedVault(
            targetAPY,
            lockPeriodDays,
            deathDateDays,
            feePercentage,
            traderWallet,
            address(governanceToken),
            minDeposit,
            maxDeposit,
            maxTotalDeposit,
            vaultTokenName,
            vaultTokenSymbol
        );
        
        vaultAddress = address(vault);
        
        // Enregistrer le vault
        allVaults.push(vaultAddress);
        isVault[vaultAddress] = true;
        
        // Catégoriser
        vaultsByStrategy[strategyId].push(vaultAddress);
        vaultsByTrader[traderWallet].push(vaultAddress);
        
        // Enregistrer le vault avec le governance token
        governanceToken.registerVault(vaultAddress);
        
        emit VaultCreated(
            vaultAddress,
            msg.sender,
            traderWallet,
            strategyId,
            targetAPY,
            lockPeriodDays,
            strategyName
        );
        
        return vaultAddress;
    }
    
    /**
     * @notice Obtient tous les vaults
     */
    function getAllVaults() external view returns (address[] memory) {
        return allVaults;
    }
    
    /**
     * @notice Obtient le nombre de vaults
     */
    function getVaultCount() external view returns (uint256) {
        return allVaults.length;
    }
    
    /**
     * @notice Obtient les vaults par stratégie
     */
    function getVaultsByStrategy(uint256 strategyId) external view returns (address[] memory) {
        return vaultsByStrategy[strategyId];
    }
    
    /**
     * @notice Obtient les vaults par trader
     */
    function getVaultsByTrader(address trader) external view returns (address[] memory) {
        return vaultsByTrader[trader];
    }
    
    /**
     * @notice Convertit uint en string
     */
    function _uint2str(uint256 _i) internal pure returns (string memory) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint256 k = len;
        while (_i != 0) {
            k = k-1;
            uint8 temp = (48 + uint8(_i - _i / 10 * 10));
            bytes1 b1 = bytes1(temp);
            bstr[k] = b1;
            _i /= 10;
        }
        return string(bstr);
    }
}
