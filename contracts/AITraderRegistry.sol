// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title AITraderRegistry
 * @notice Registry central pour les traders IA
 */
contract AITraderRegistry {
    
    struct TraderInfo {
        address wallet;
        bytes32 publicKeyHash;
        bytes32 attestationHash;
        uint256 registrationTime;
        bool isActive;
        string metadataURI;
        uint256 totalVaults;
        uint256 totalVolume;
        uint256 totalFees;
    }
    
    mapping(address => TraderInfo) public traders;
    address[] public traderList;
    
    mapping(address => address[]) public traderVaults;
    
    // Events
    event TraderRegistered(
        address indexed trader,
        bytes32 publicKeyHash,
        bytes32 attestationHash
    );
    event TraderDeactivated(address indexed trader);
    event VaultRegistered(address indexed trader, address indexed vault);
    event TraderStatsUpdated(address indexed trader, uint256 volume, uint256 fees);
    
    /**
     * @notice Enregistre un nouveau trader IA
     */
    function registerTrader(
        bytes32 publicKeyHash,
        bytes32 attestationHash,
        string calldata metadataURI
    ) external {
        require(!traders[msg.sender].isActive, "Already registered");
        require(publicKeyHash != bytes32(0), "Invalid public key hash");
        
        traders[msg.sender] = TraderInfo({
            wallet: msg.sender,
            publicKeyHash: publicKeyHash,
            attestationHash: attestationHash,
            registrationTime: block.timestamp,
            isActive: true,
            metadataURI: metadataURI,
            totalVaults: 0,
            totalVolume: 0,
            totalFees: 0
        });
        
        traderList.push(msg.sender);
        
        emit TraderRegistered(msg.sender, publicKeyHash, attestationHash);
    }
    
    /**
     * @notice Enregistre un vault avec le trader
     */
    function registerVault(address vault) external {
        require(traders[msg.sender].isActive, "Trader not registered");
        require(vault != address(0), "Invalid vault");
        
        traderVaults[msg.sender].push(vault);
        traders[msg.sender].totalVaults++;
        
        emit VaultRegistered(msg.sender, vault);
    }
    
    /**
     * @notice Met à jour les statistiques du trader
     */
    function updateStats(uint256 volume, uint256 fees) external {
        require(traders[msg.sender].isActive, "Trader not active");
        
        traders[msg.sender].totalVolume += volume;
        traders[msg.sender].totalFees += fees;
        
        emit TraderStatsUpdated(msg.sender, volume, fees);
    }
    
    /**
     * @notice Vérifie la signature du trader
     */
    function verifyTraderSignature(
        address trader,
        bytes32 messageHash,
        bytes memory signature
    ) public view returns (bool) {
        require(traders[trader].isActive, "Trader not active");
        
        address signer = recoverSigner(messageHash, signature);
        return signer == trader;
    }
    
    /**
     * @notice Récupère le signataire d'une signature
     */
    function recoverSigner(
        bytes32 messageHash,
        bytes memory signature
    ) internal pure returns (address) {
        require(signature.length == 65, "Invalid signature length");
        
        bytes32 r;
        bytes32 s;
        uint8 v;
        
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        
        return ecrecover(messageHash, v, r, s);
    }
    
    /**
     * @notice Obtient les vaults d'un trader
     */
    function getTraderVaults(address trader) external view returns (address[] memory) {
        return traderVaults[trader];
    }
    
    /**
     * @notice Obtient les infos d'un trader
     */
    function getTraderInfo(address trader) external view returns (
        bytes32 publicKeyHash,
        bytes32 attestationHash,
        uint256 registrationTime,
        bool isActive,
        string memory metadataURI,
        uint256 vaultCount,
        uint256 totalVolume,
        uint256 totalFees
    ) {
        TraderInfo memory info = traders[trader];
        return (
            info.publicKeyHash,
            info.attestationHash,
            info.registrationTime,
            info.isActive,
            info.metadataURI,
            info.totalVaults,
            info.totalVolume,
            info.totalFees
        );
    }
    
    /**
     * @notice Désactive un trader
     */
    function deactivateTrader() external {
        require(traders[msg.sender].isActive, "Not active");
        traders[msg.sender].isActive = false;
        
        emit TraderDeactivated(msg.sender);
    }
    
    /**
     * @notice Obtient tous les traders
     */
    function getAllTraders() external view returns (address[] memory) {
        return traderList;
    }
}
