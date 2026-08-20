# MacBook Checker

Petit script macOS, lisible et non destructif, pour contrôler un MacBook d'occasion avant achat.

Configuration vérifiée par défaut :

- Apple M3 Max ;
- 128 Go de mémoire unifiée ;
- SSD interne 2 To.

Le script contrôle aussi le numéro de série, les cœurs CPU/GPU, SMART et l'usure NVMe lorsque macOS les expose, la batterie, le verrouillage d'activation et l'inscription DEP/MDM active.

## Exécution

Copier le dossier sur le Mac à tester, ouvrir Terminal dans ce dossier, puis lancer :

```bash
chmod +x macbook-checker.sh
./macbook-checker.sh
```

Aucun `sudo` n'est demandé. Le script ne modifie rien et n'effectue aucun accès réseau.

Pour enregistrer le résultat sur le Bureau :

```bash
./macbook-checker.sh --save "$HOME/Desktop/rapport-macbook.txt"
```

Pour vérifier aussi le nombre de cœurs GPU annoncé par le vendeur :

```bash
./macbook-checker.sh --gpu 40
```

Les attentes sont configurables :

```bash
./macbook-checker.sh --chip "Apple M3 Max" --ram 128 --disk 2 --gpu 40
```

Afficher toutes les options :

```bash
./macbook-checker.sh --help
```

## Vérification sans script

Si le vendeur refuse l'exécution du script, suivre le guide [VERIFICATION-MANUELLE.md](VERIFICATION-MANUELLE.md). Il regroupe les commandes macOS natives à saisir une par une, les résultats attendus et les vérifications à effectuer après l'effacement.

## Interprétation

- `[ OK ]` : contrôle conforme ;
- `[WARN]` : élément à examiner ou vérification manuelle nécessaire ;
- `[FAIL]` : différence avec la configuration attendue ou anomalie importante.

Le code de sortie est `0` sans échec et `1` si au moins un échec est détecté.

## Limites importantes

Le script ne remplace pas les étapes suivantes :

1. vérifier le numéro de série sur [checkcoverage.apple.com](https://checkcoverage.apple.com/) ;
2. demander au vendeur de désactiver **Localiser mon Mac** et de se déconnecter de son compte Apple ;
3. utiliser **Effacer contenu et réglages** ;
4. refaire la configuration initiale avec une connexion Internet ;
5. vérifier qu'aucun écran **Gestion à distance** et aucun verrouillage d'activation n'apparaissent ;
6. lancer Apple Diagnostics et tester physiquement l'écran, le clavier, Touch ID, la caméra, le son et tous les ports.

Une absence de MDM dans la session actuelle ne garantit pas qu'un rattachement Apple Business Manager ne réapparaisse pas après l'effacement. C'est pourquoi l'activation en ligne avant paiement est indispensable.
