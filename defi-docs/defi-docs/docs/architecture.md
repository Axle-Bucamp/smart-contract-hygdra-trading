---
sidebar_position: 2
---

# Architecture du Système

Le système est conçu autour d'une architecture modulaire et décentralisée, composée de plusieurs contrats intelligents qui interagissent pour fournir une plateforme de vaults sécurisée et efficace.

## Composants Principaux

| Contrat             | Rôle                                                                                                                              |
| ------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| `FeeBasedVault`     | Le cœur du système. Gère les dépôts, les retraits, le calcul des rendements et la distribution des frais. Chaque vault est un contrat indépendant. |
| `VaultToken`        | Un token ERC20 qui représente la part d'un utilisateur dans un vault spécifique.                                                    |
| `GovernanceToken`   | Le token de gouvernance (VGT) du protocole, utilisé pour le staking, les récompenses et le vote.                                     |
| `VaultFactory`      | Une usine à contrats qui déploie et enregistre de nouveaux vaults.                                                                 |
| `AITraderRegistry`  | Un registre pour les traders IA, permettant de vérifier leur identité et leurs performances.                                        |
| `VaultMonitor`      | Un contrat de surveillance qui vérifie la santé des vaults et peut déclencher des actions d'urgence.                                |

## Flux de Données et Interactions

Le diagramme ci-dessous illustre les interactions entre les différents contrats :

```mermaid
graph TD
    A[Utilisateur] -->|Dépose des ETH| B(FeeBasedVault)
    B -->|Mint| C(VaultToken)
    B -->|Envoie des fonds| D(Système de Trading Externe)
    D -->|Retourne des profits| B
    B -->|Distribue des récompenses| E(GovernanceToken)
    F[Trader IA] -->|S'enregistre| G(AITraderRegistry)
    H[VaultFactory] -->|Crée| B
    I[VaultMonitor] -->|Surveille| B
```

### Explication du Flux

1.  **Dépôt de l'Utilisateur** : Un utilisateur dépose des ETH dans un `FeeBasedVault` qui correspond à une stratégie de trading qui l'intéresse.
2.  **Minting de VaultToken** : En retour, le vault mint des `VaultToken` pour l'utilisateur, représentant sa part dans le vault.
3.  **Trading** : Le `FeeBasedVault` envoie les fonds au système de trading externe, qui est géré par un trader IA enregistré.
4.  **Profits** : Le système de trading retourne les profits (ou les pertes) au `FeeBasedVault`.
5.  **Récompenses** : Une partie des profits est utilisée pour acheter et brûler des `GovernanceToken` (VGT) ou est distribuée aux stakers de VGT.
6.  **Surveillance** : Le `VaultMonitor` surveille en permanence la santé de chaque vault, s'assurant que les réserves sont suffisantes pour couvrir les retraits.
