// Configuration des contrats déployés
export const CONTRACTS = {
  // Adresses des contrats (à mettre à jour après déploiement)
  GOVERNANCE_TOKEN: import.meta.env.VITE_GOVERNANCE_TOKEN_ADDRESS || "0x5FC8d32690cc91D4c39d9d3abcBD16989F875707",
  AI_TRADER_REGISTRY: import.meta.env.VITE_AI_TRADER_REGISTRY_ADDRESS || "0x0165878A594ca255338adfa4d48449f69242Eb8F",
  VAULT_FACTORY: import.meta.env.VITE_VAULT_FACTORY_ADDRESS || "0xa513E6E4b8f2a923D98304ec87F64353C4D5C853",
  VAULT_MONITOR: import.meta.env.VITE_VAULT_MONITOR_ADDRESS || "0x2279B7A0a67DB372996a5FaB50D91eAA73d2eBe6",
};

// Vaults créés (exemple - à charger dynamiquement depuis la factory)
export const EXAMPLE_VAULTS = [
  {
    name: "Conservative Growth",
    address: "0x9bd03768a7DCc129555dE410FF8E85528A4F88b5",
    apy: 5,
    lockPeriod: 365,
    strategy: "low-frequency-arbitrage",
  },
  {
    name: "Balanced Strategy",
    address: "0x440C0fCDC317D69606eabc35C0F676D1a8251Ee1",
    apy: 8,
    lockPeriod: 180,
    strategy: "medium-frequency-trading",
  },
  {
    name: "Aggressive Alpha",
    address: "0x80E2E2367C5E9D070Ae2d6d50bF0cdF6360a7151",
    apy: 12,
    lockPeriod: 90,
    strategy: "high-frequency-mev",
  },
];

// Configuration réseau
export const NETWORK_CONFIG = {
  chainId: 31337, // Hardhat local
  chainName: "Hardhat Local",
  rpcUrl: "http://127.0.0.1:8545",
};

// Configuration Sepolia
export const SEPOLIA_CONFIG = {
  chainId: 11155111,
  chainName: "Sepolia",
  rpcUrl: "https://rpc.sepolia.org",
  blockExplorer: "https://sepolia.etherscan.io",
};
