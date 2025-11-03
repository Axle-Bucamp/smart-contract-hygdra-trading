import hre from "hardhat";
import fs from "fs";
import path from "path";
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Configuration des vaults à déployer
const VAULT_CONFIGS = [
  {
    name: "Conservative Growth",
    targetAPY: 500,        // 5%
    lockPeriodDays: 365,   // 1 an
    deathDateDays: 730,    // 2 ans
    feePercentage: 50,     // 0.5%
    minDeposit: hre.ethers.parseEther("0.1"),
    maxDeposit: hre.ethers.parseEther("100"),
    maxTotalDeposit: hre.ethers.parseEther("10000"),
    strategyId: 1,
    strategyType: "low-frequency-arbitrage",
  },
  {
    name: "Balanced Strategy",
    targetAPY: 800,        // 8%
    lockPeriodDays: 180,   // 6 mois
    deathDateDays: 730,
    feePercentage: 75,     // 0.75%
    minDeposit: hre.ethers.parseEther("0.1"),
    maxDeposit: hre.ethers.parseEther("50"),
    maxTotalDeposit: hre.ethers.parseEther("5000"),
    strategyId: 2,
    strategyType: "medium-frequency-trading",
  },
  {
    name: "Aggressive Alpha",
    targetAPY: 1200,       // 12%
    lockPeriodDays: 90,    // 3 mois
    deathDateDays: 365,
    feePercentage: 100,    // 1%
    minDeposit: hre.ethers.parseEther("0.1"),
    maxDeposit: hre.ethers.parseEther("25"),
    maxTotalDeposit: hre.ethers.parseEther("2500"),
    strategyId: 3,
    strategyType: "high-frequency-mev",
  },
];

async function main() {
  console.log("🚀 Déploiement du Système DeFi Vault");
  console.log("=".repeat(60));
  
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deployer:", deployer.address);
  console.log("Balance:", hre.ethers.formatEther(await hre.ethers.provider.getBalance(deployer.address)), "ETH");
  
  const network = await hre.ethers.provider.getNetwork();
  console.log("Network:", network.name, "(chainId:", network.chainId.toString() + ")");
  console.log("");
  
  // Adresse du trader IA (à configurer)
  const aiTraderWallet = process.env.AI_TRADER_WALLET || deployer.address;
  console.log("AI Trader Wallet:", aiTraderWallet);
  console.log("");
  
  const deployedContracts = {};
  
  // ============================================
  // Étape 1: Déployer GovernanceToken
  // ============================================
  console.log("📝 Étape 1: Déploiement du GovernanceToken...");
  const GovernanceToken = await hre.ethers.getContractFactory("GovernanceToken");
  const governanceToken = await GovernanceToken.deploy();
  await governanceToken.waitForDeployment();
  const govTokenAddress = await governanceToken.getAddress();
  console.log("✅ GovernanceToken déployé:", govTokenAddress);
  deployedContracts.governanceToken = govTokenAddress;
  console.log("");
  
  // ============================================
  // Étape 2: Déployer AITraderRegistry
  // ============================================
  console.log("📝 Étape 2: Déploiement du AITraderRegistry...");
  const AITraderRegistry = await hre.ethers.getContractFactory("AITraderRegistry");
  const registry = await AITraderRegistry.deploy();
  await registry.waitForDeployment();
  const registryAddress = await registry.getAddress();
  console.log("✅ AITraderRegistry déployé:", registryAddress);
  deployedContracts.aiTraderRegistry = registryAddress;
  console.log("");
  
  // ============================================
  // Étape 3: Déployer VaultFactory
  // ============================================
  console.log("📝 Étape 3: Déploiement du VaultFactory...");
  const VaultFactory = await hre.ethers.getContractFactory("VaultFactory");
  const factory = await VaultFactory.deploy(govTokenAddress);
  await factory.waitForDeployment();
  const factoryAddress = await factory.getAddress();
  console.log("✅ VaultFactory déployé:", factoryAddress);
  deployedContracts.vaultFactory = factoryAddress;
  console.log("");
  
  // ============================================
  // Étape 4: Déployer VaultMonitor
  // ============================================
  console.log("📝 Étape 4: Déploiement du VaultMonitor...");
  const VaultMonitor = await hre.ethers.getContractFactory("VaultMonitor");
  const monitor = await VaultMonitor.deploy(factoryAddress);
  await monitor.waitForDeployment();
  const monitorAddress = await monitor.getAddress();
  console.log("✅ VaultMonitor déployé:", monitorAddress);
  deployedContracts.vaultMonitor = monitorAddress;
  console.log("");
  
  // ============================================
  // Étape 5: Configuration des permissions
  // ============================================
  console.log("📝 Étape 5: Configuration terminée");
  console.log("✅ Les vaults pourront s'auto-enregistrer");
  console.log("");
  
  // ============================================
  // Étape 6: Créer les vaults initiaux
  // ============================================
  console.log("📝 Étape 6: Création des vaults initiaux...");
  const vaultAddresses = [];
  
  for (const vaultConfig of VAULT_CONFIGS) {
    console.log(`\n  Création: ${vaultConfig.name}`);
    console.log(`    APY: ${vaultConfig.targetAPY / 100}%`);
    console.log(`    Lock: ${vaultConfig.lockPeriodDays} jours`);
    console.log(`    Min Deposit: ${hre.ethers.formatEther(vaultConfig.minDeposit)} ETH`);
    console.log(`    Max Deposit: ${hre.ethers.formatEther(vaultConfig.maxDeposit)} ETH`);
    
    const tx = await factory.createVault(
      vaultConfig.targetAPY,
      vaultConfig.lockPeriodDays,
      vaultConfig.deathDateDays,
      vaultConfig.feePercentage,
      aiTraderWallet,
      vaultConfig.strategyId,
      vaultConfig.minDeposit,
      vaultConfig.maxDeposit,
      vaultConfig.maxTotalDeposit,
      vaultConfig.name
    );
    
    const receipt = await tx.wait();
    
    // Trouver l'événement VaultCreated
    const event = receipt.logs.find(log => {
      try {
        const parsed = factory.interface.parseLog(log);
        return parsed && parsed.name === 'VaultCreated';
      } catch {
        return false;
      }
    });
    
    if (event) {
      const parsed = factory.interface.parseLog(event);
      const vaultAddress = parsed.args.vault;
      vaultAddresses.push({
        name: vaultConfig.name,
        address: vaultAddress,
        strategyId: vaultConfig.strategyId,
        config: vaultConfig,
      });
      console.log(`  ✅ ${vaultConfig.name}: ${vaultAddress}`);
    }
  }
  
  deployedContracts.vaults = vaultAddresses;
  console.log("");
  
  // ============================================
  // Étape 6: Résumé du déploiement
  // ============================================
  console.log("=".repeat(60));
  console.log("✅ DÉPLOIEMENT TERMINÉ");
  console.log("=".repeat(60));
  console.log("");
  console.log("📋 Adresses des contrats:");
  console.log("  GovernanceToken:", deployedContracts.governanceToken);
  console.log("  AITraderRegistry:", deployedContracts.aiTraderRegistry);
  console.log("  VaultFactory:", deployedContracts.vaultFactory);
  console.log("  VaultMonitor:", deployedContracts.vaultMonitor);
  console.log("");
  console.log("📋 Vaults créés:");
  for (const vault of vaultAddresses) {
    console.log(`  ${vault.name}: ${vault.address}`);
  }
  console.log("");
  
  // ============================================
  // Sauvegarder les adresses dans un fichier
  // ============================================
  const deploymentInfo = {
    network: network.name,
    chainId: network.chainId.toString(),
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: deployedContracts,
  };
  
  const deploymentsDir = path.join(__dirname, "..", "deployments");
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir);
  }
  
  const filename = `deployment-${network.name}-${Date.now()}.json`;
  const filepath = path.join(deploymentsDir, filename);
  // Convertir les BigInt en string pour la sérialisation
  const jsonString = JSON.stringify(deploymentInfo, (key, value) =>
    typeof value === 'bigint' ? value.toString() : value
  , 2);
  fs.writeFileSync(filepath, jsonString);
  
  console.log("💾 Informations de déploiement sauvegardées dans:", filename);
  console.log("");
  
  // ============================================
  // Instructions post-déploiement
  // ============================================
  console.log("=".repeat(60));
  console.log("📝 PROCHAINES ÉTAPES");
  console.log("=".repeat(60));
  console.log("");
  console.log("1. Enregistrer le trader IA:");
  console.log(`   - Adresse du registry: ${deployedContracts.aiTraderRegistry}`);
  console.log(`   - Le trader doit appeler registerTrader() avec son attestation`);
  console.log("");
  console.log("2. Configurer le bot de trading:");
  console.log(`   - Factory: ${deployedContracts.vaultFactory}`);
  console.log(`   - Registry: ${deployedContracts.aiTraderRegistry}`);
  console.log(`   - Trader Wallet: ${aiTraderWallet}`);
  console.log("");
  console.log("3. Vérifier les contrats sur l'explorateur:");
  console.log(`   npx hardhat verify --network ${network.name} ${deployedContracts.governanceToken}`);
  console.log("");
  console.log("4. Tester avec un petit dépôt:");
  console.log(`   - Utiliser le vault: ${vaultAddresses[0].address}`);
  console.log(`   - Montant minimum: ${hre.ethers.formatEther(VAULT_CONFIGS[0].minDeposit)} ETH`);
  console.log("");
  console.log("=".repeat(60));
  
  return deployedContracts;
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
