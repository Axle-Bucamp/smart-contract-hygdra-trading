---
sidebar_position: 4
---

# Sécurité

La sécurité est la priorité absolue de ce système. Plusieurs mécanismes ont été mis en place pour protéger les fonds des utilisateurs et garantir la stabilité du protocole.

## Circuit Breaker

Chaque `FeeBasedVault` est équipé d'un mécanisme de "circuit breaker". Si des pertes anormales sont détectées ou si le ratio de réserves tombe en dessous d'un certain seuil, le circuit breaker peut être déclenché. Cela met en pause toutes les activités du vault, y compris les dépôts et les retraits, donnant le temps à l'équipe de développement ou à la gouvernance de la DAO d'enquêter et de résoudre le problème.

## Surveillance Continue

Le `VaultMonitor` est un contrat intelligent qui surveille en permanence la santé de tous les vaults. Il vérifie des paramètres clés tels que :

- Le ratio de réserves (le montant des fonds disponibles par rapport aux dépôts totaux)
- La performance du trading
- L'activité du trader IA

Si le moniteur détecte une anomalie, il peut émettre une alerte ou, dans les cas graves, déclencher automatiquement le circuit breaker.

## Rôles et Contrôles d'Accès

Le système utilise un système de contrôle d'accès basé sur les rôles pour garantir que seules les entités autorisées peuvent effectuer des actions sensibles. Les rôles principaux sont :

- **TRADER_ROLE** : Permet au trader IA de gérer les fonds du vault.
- **EMERGENCY_ROLE** : Permet à un comité d'urgence de déclencher le circuit breaker.
- **CIRCUIT_BREAKER_ROLE** : Permet à la gouvernance de la DAO de gérer le circuit breaker.

## Audits et Vérifications

Le code des contrats intelligents a été conçu pour être aussi simple et lisible que possible afin de faciliter les audits. Avant tout déploiement sur le mainnet, le code sera soumis à des audits de sécurité rigoureux par des entreprises tierces réputées.
