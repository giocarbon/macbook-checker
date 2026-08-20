# Vérification manuelle d’un MacBook d’occasion

Cette procédure permet de contrôler un MacBook sans télécharger ni exécuter de script. Toutes les commandes utilisent uniquement les outils intégrés à macOS.

Pour la configuration visée ici, les valeurs attendues sont :

- **puce : Apple M3 Max** ;
- **mémoire unifiée : 128 Go** ;
- **SSD interne : 2 To** ;
- pour la configuration M3 Max acceptant 128 Go : **CPU 16 cœurs et GPU 40 cœurs**.

> Ouvrir **Terminal** avec `Cmd + Espace`, saisir `Terminal`, puis appuyer sur Entrée. Ces commandes ne demandent pas `sudo`, ne modifient rien et n’envoient aucune information sur Internet.

## 1. Modèle, puce, mémoire et numéro de série

```bash
system_profiler SPHardwareDataType
```

Contrôler notamment :

```text
Model Name / Nom du modèle       : MacBook Pro
Chip / Puce                      : Apple M3 Max
Memory / Mémoire                 : 128 GB
Total Number of Cores            : 16
Serial Number / Numéro de série  : …
```

Le libellé exact dépend de la langue et de la version de macOS.

### Contrôle indépendant de la mémoire

```bash
sysctl -n hw.memsize
```

Pour 128 Go, la valeur attendue est normalement :

```text
137438953472
```

Pour afficher directement la valeur en Go :

```bash
sysctl -n hw.memsize | awk '{printf "%.0f Go\n", $1/1024/1024/1024}'
```

Résultat attendu :

```text
128 Go
```

## 2. GPU et écran intégré

```bash
system_profiler SPDisplaysDataType
```

Pour la configuration M3 Max avec 128 Go, contrôler notamment :

```text
Chipset Model / Modèle du jeu de composants : Apple M3 Max
Total Number of Cores / Nombre total de cœurs : 40
```

Vérifier aussi que l’écran intégré est détecté comme **Color LCD / Écran LCD couleur** ou **Built-in Liquid Retina XDR**.

## 3. Identifier le SSD interne

```bash
diskutil list internal physical
```

La première ligne doit ressembler à :

```text
/dev/disk0 (internal, physical)
```

Noter l’identifiant, par exemple `disk0`. Il peut exceptionnellement être différent.

Afficher ensuite ses informations en remplaçant `disk0` si nécessaire :

```bash
diskutil info disk0
```

Contrôler :

- **Device Location / Emplacement : Internal** ;
- **Solid State : Yes** ;
- **SMART Status : Verified** ;
- **Disk Size : environ 2.0 TB**.

Un SSD commercialisé comme 2 To doit afficher environ **2 000 milliards d’octets**. L’espace utilisable dans macOS peut être plus faible à cause du formatage.

### Informations détaillées d’usure du SSD

```bash
diskutil info -plist disk0 | plutil -p -
```

Si macOS expose les données NVMe, rechercher dans le résultat :

- `PERCENTAGE_USED` : pourcentage d’usure déclaré, plus bas = mieux ;
- `MEDIA_ERRORS_0` : idéalement `0` ;
- `POWER_ON_HOURS_0` : heures de fonctionnement ;
- `SMARTStatus` : doit être `Verified`.

Ces données peuvent être absentes selon la version de macOS.

## 4. Batterie

```bash
system_profiler SPPowerDataType
```

Dans la partie batterie, contrôler :

- **Cycle Count / Nombre de cycles** ;
- **Condition / État** : idéalement `Normal` ou `Good` ;
- **Maximum Capacity / Capacité maximale**.

Repères pratiques :

- capacité maximale supérieure ou égale à 85 % : généralement correcte pour une occasion ;
- entre 80 et 84 % : usure notable à intégrer dans le prix ;
- sous 80 % : remplacement potentiellement à prévoir ;
- proche de 1 000 cycles : batterie fortement utilisée.

Ces seuils sont des indications et non un diagnostic Apple.

## 5. Vérifier l’inscription à une entreprise

```bash
profiles status -type enrollment
```

Résultat rassurant :

```text
Enrolled via DEP: No
MDM enrollment: No
```

Afficher aussi les profils de configuration détectés :

```bash
system_profiler SPConfigurationProfileDataType
```

L’absence d’inscription visible dans la session actuelle ne garantit pas qu’une gestion d’entreprise ne réapparaisse pas après effacement.

## 6. Vérifier le verrouillage d’activation

La commande suivante inclut généralement son statut :

```bash
system_profiler SPHardwareDataType
```

Chercher **Activation Lock Status / État du verrouillage d’activation**.

Si le verrouillage est activé pendant que le vendeur utilise encore son Mac, ce n’est pas nécessairement anormal. En revanche, avant la vente, le vendeur doit :

1. se déconnecter de son compte Apple ;
2. désactiver **Localiser mon Mac** ;
3. utiliser **Réglages Système → Général → Transférer ou réinitialiser → Effacer contenu et réglages**.

## 7. Version de macOS

```bash
sw_vers
```

Cette commande affiche la version et le numéro de build de macOS.

## 8. Rapport natif complet en une commande

Si le vendeur accepte une seule commande Apple, utiliser :

```bash
system_profiler SPHardwareDataType SPDisplaysDataType SPStorageDataType SPPowerDataType
```

Elle peut prendre quelques secondes et ne fait que lire les informations système.

## 9. Vérifier le numéro de série auprès d’Apple

Copier le numéro de série obtenu avec `system_profiler SPHardwareDataType`, puis ouvrir :

<https://checkcoverage.apple.com/>

Vérifier que le modèle présenté par Apple correspond au Mac. Comparer aussi le numéro avec la facture originale et la boîte, si elles sont disponibles.

Ne publiez pas le numéro de série dans une annonce ou un rapport public.

## 10. Apple Diagnostics

Sur un Mac Apple Silicon :

1. éteindre complètement le Mac ;
2. maintenir le bouton d’alimentation jusqu’à l’apparition des options de démarrage ;
3. maintenir `Cmd + D` ;
4. lancer le diagnostic et noter tout code d’erreur.

## 11. Étape indispensable avant paiement

Même si toutes les commandes sont correctes :

1. faire effacer complètement le Mac par le vendeur ;
2. connecter le Mac à Internet ;
3. commencer la configuration initiale ;
4. vérifier qu’aucun identifiant Apple de l’ancien propriétaire n’est demandé ;
5. vérifier qu’aucun écran **Gestion à distance** n’apparaît.

Ne finalisez pas l’achat avant cette activation en ligne. C’est le contrôle le plus important contre le verrouillage d’activation et le rattachement à une entreprise.

## 12. Contrôles physiques

Les commandes ne permettent pas de tout tester. Vérifier également :

- pixels morts, luminosité et traces sur l’écran ;
- clavier, rétroéclairage, trackpad et Touch ID ;
- webcam, microphones et haut-parleurs ;
- Wi-Fi et Bluetooth ;
- MagSafe, HDMI, lecteur SD et chaque port Thunderbolt/USB-C ;
- chargeur fourni et puissance annoncée ;
- chocs, vis abîmées, traces de liquide ou gonflement du châssis.
