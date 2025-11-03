---
sidebar_position: 3
---

# Tokenomie

La tokenomie du système est conçue pour être durable et pour aligner les intérêts de tous les participants. Elle repose sur deux tokens principaux : le `VaultToken` et le `GovernanceToken` (VGT).

## VaultToken (vToken)

Chaque vault a son propre `VaultToken`, qui est un token ERC20. Lorsqu'un utilisateur dépose des fonds dans un vault, il reçoit des `vToken` en proportion de sa part dans le total des actifs du vault. La valeur de chaque `vToken` augmente à mesure que le vault génère des profits.

### Mécanisme de Dévaluation

Une caractéristique clé du `VaultToken` est son mécanisme de dévaluation intégré. En cas de pertes importantes subies par le système de trading, la valeur du `vToken` peut être ajustée à la baisse. Cela garantit que les pertes sont partagées équitablement entre tous les détenteurs de `vToken` et empêche une situation où les premiers utilisateurs à retirer leurs fonds échappent aux pertes, laissant les autres avec un fardeau plus lourd.

## GovernanceToken (VGT)

Le `GovernanceToken` (VGT) est le token central du protocole. Il a plusieurs fonctions :

- **Staking** : Les détenteurs de VGT peuvent staker leurs tokens pour recevoir une partie des frais générés par le protocole.
- **Gouvernance** : Les détenteurs de VGT peuvent voter sur les propositions de gouvernance, telles que les mises à jour du protocole, les changements de frais, et l'ajout de nouvelles stratégies de trading.
- **Buyback and Burn** : Une partie des profits générés par les vaults est utilisée pour racheter des VGT sur le marché et les brûler, ce qui réduit l'offre et augmente la valeur du token au fil du temps.

### Distribution des Tokens

| Allocation        | Pourcentage |
| ----------------- | ----------- |
| Équipe de Développement | 5%          |
| Trésorerie de la DAO | 15%         |
| Récompenses de Staking | 40%         |
| Airdrops et Marketing | 10%         |
| Fonds de l'Écosystème | 30%         |
