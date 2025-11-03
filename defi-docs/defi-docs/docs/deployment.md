---
sidebar_position: 5
---

# Déploiement

Cette section décrit les étapes nécessaires pour déployer le système de vaults DeFi sur un réseau local, un testnet ou le mainnet.

## Prérequis

- Node.js v18+
- pnpm
- Un wallet Ethereum avec des fonds pour le gaz

## Configuration

1.  Clonez le dépôt :

    ```bash
    git clone <URL_DU_REPO>
    cd defi-vault-system
    ```

2.  Installez les dépendances :

    ```bash
    pnpm install
    ```

3.  Créez un fichier `.env` à partir de l'exemple `.env.example` et remplissez les variables d'environnement :

    - `SEPOLIA_RPC_URL` : L'URL de votre nœud RPC pour le testnet Sepolia.
    - `PRIVATE_KEY` : La clé privée de votre wallet de déploiement.
    - `AI_TRADER_WALLET` : L'adresse du wallet du trader IA.

## Déploiement sur un Réseau Local

Pour tester le système localement, vous pouvez utiliser le réseau Hardhat intégré :

1.  Démarrez un nœud Hardhat dans un terminal :

    ```bash
    npx hardhat node
    ```

2.  Dans un autre terminal, exécutez le script de déploiement :

    ```bash
    npx hardhat run scripts/deploy.js --network localhost
    ```

## Déploiement sur un Testnet (Sepolia)

Pour déployer sur le testnet Sepolia, assurez-vous que votre fichier `.env` est correctement configuré et que votre wallet de déploiement a des fonds Sepolia ETH. Ensuite, exécutez la commande suivante :

```bash
npx hardhat run scripts/deploy.js --network sepolia
```

## Déploiement sur le Mainnet

Le déploiement sur le mainnet doit être effectué avec une extrême prudence. Il est recommandé d'utiliser un service de déploiement sécurisé comme Gnosis Safe. Les réseaux de layer 2 comme Arbitrum, Optimism ou Base sont recommandés pour réduire les coûts de gaz.

```bash
npx hardhat run scripts/deploy.js --network arbitrum
```
