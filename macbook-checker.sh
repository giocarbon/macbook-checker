#!/bin/bash
# Vérification locale et non destructive d'un MacBook d'occasion.
# Aucun sudo, aucune modification système, aucune donnée envoyée sur Internet.

set -u

EXPECTED_CHIP="Apple M3 Max"
EXPECTED_RAM_GB=128
EXPECTED_DISK_TB=2
EXPECTED_GPU_CORES=""
REPORT_FILE=""
NO_COLOR=0
PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

usage() {
  cat <<'EOF'
Usage: ./macbook-checker.sh [options]

Vérifie par défaut un MacBook Pro Apple M3 Max, 128 Go de RAM et SSD 2 To.

Options :
  --chip "Apple M3 Max"   Puce attendue
  --ram 128                RAM attendue en Go
  --disk 2                 SSD interne attendu en To (décimal)
  --gpu 40                 Nombre de cœurs GPU attendu (optionnel)
  --save CHEMIN            Enregistrer aussi le rapport dans un fichier
  --no-color               Désactiver les couleurs
  -h, --help               Afficher cette aide

Codes de sortie :
  0  aucune anomalie bloquante détectée
  1  au moins un échec ou une information essentielle illisible
  2  mauvais usage ou système incompatible
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --chip)
      [ "$#" -ge 2 ] || { echo "Valeur manquante après --chip" >&2; exit 2; }
      EXPECTED_CHIP=$2; shift 2 ;;
    --ram)
      [ "$#" -ge 2 ] || { echo "Valeur manquante après --ram" >&2; exit 2; }
      EXPECTED_RAM_GB=$2; shift 2 ;;
    --disk)
      [ "$#" -ge 2 ] || { echo "Valeur manquante après --disk" >&2; exit 2; }
      EXPECTED_DISK_TB=$2; shift 2 ;;
    --gpu)
      [ "$#" -ge 2 ] || { echo "Valeur manquante après --gpu" >&2; exit 2; }
      EXPECTED_GPU_CORES=$2; shift 2 ;;
    --save)
      [ "$#" -ge 2 ] || { echo "Valeur manquante après --save" >&2; exit 2; }
      REPORT_FILE=$2; shift 2 ;;
    --no-color)
      NO_COLOR=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "Option inconnue : $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

case "$EXPECTED_RAM_GB:$EXPECTED_DISK_TB" in
  *[!0-9:]*|:*|*:) echo "--ram et --disk doivent être des nombres entiers positifs." >&2; exit 2 ;;
esac
[ -z "$EXPECTED_GPU_CORES" ] || case "$EXPECTED_GPU_CORES" in
  *[!0-9]*|'') echo "--gpu doit être un nombre entier positif." >&2; exit 2 ;;
esac

if [ "$(uname -s)" != "Darwin" ]; then
  echo "Ce script doit être exécuté sous macOS." >&2
  exit 2
fi

if [ -n "$REPORT_FILE" ]; then
  REPORT_DIR=$(dirname "$REPORT_FILE")
  if [ ! -d "$REPORT_DIR" ] || ! : > "$REPORT_FILE" 2>/dev/null; then
    echo "Impossible d'écrire le rapport : $REPORT_FILE" >&2
    exit 2
  fi
fi

if [ "$NO_COLOR" -eq 0 ] && [ -t 1 ]; then
  GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; BLUE='\033[36m'; BOLD='\033[1m'; RESET='\033[0m'
else
  GREEN=''; YELLOW=''; RED=''; BLUE=''; BOLD=''; RESET=''
fi

emit() {
  printf '%b\n' "$1"
  if [ -n "$REPORT_FILE" ]; then
    # Retire les séquences ANSI avant l'enregistrement.
    printf '%b\n' "$1" | sed $'s/\033\[[0-9;]*m//g' >> "$REPORT_FILE"
  fi
}

section() { emit "\n${BOLD}=== $1 ===${RESET}"; }
info()    { emit "${BLUE}[INFO]${RESET} $*"; }
pass()    { PASS_COUNT=$((PASS_COUNT + 1)); emit "${GREEN}[ OK ]${RESET} $*"; }
warn()    { WARN_COUNT=$((WARN_COUNT + 1)); emit "${YELLOW}[WARN]${RESET} $*"; }
fail()    { FAIL_COUNT=$((FAIL_COUNT + 1)); emit "${RED}[FAIL]${RESET} $*"; }

TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/macbook-checker.XXXXXX") || exit 1
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM
PROFILE_JSON="$TMP_DIR/profile.json"
DISK_PLIST="$TMP_DIR/disk.plist"

json_get() {
  /usr/bin/plutil -extract "$1" raw -o - "$PROFILE_JSON" 2>/dev/null || true
}

plist_get() {
  /usr/bin/plutil -extract "$1" raw -o - "$DISK_PLIST" 2>/dev/null || true
}

emit "${BOLD}MACBOOK CHECKER — contrôle local et non destructif${RESET}"
info "Date : $(date '+%Y-%m-%d %H:%M:%S %Z')"
info "Attendu : ${EXPECTED_CHIP}, ${EXPECTED_RAM_GB} Go RAM, SSD ${EXPECTED_DISK_TB} To${EXPECTED_GPU_CORES:+, GPU ${EXPECTED_GPU_CORES} cœurs}"
info "Aucun sudo, aucune modification et aucun envoi réseau."

section "Collecte système"
if /usr/sbin/system_profiler SPHardwareDataType SPDisplaysDataType SPPowerDataType -json > "$PROFILE_JSON" 2>/dev/null && [ -s "$PROFILE_JSON" ]; then
  pass "Rapport matériel macOS collecté"
else
  fail "Impossible de lire le rapport matériel"
  emit "Relancez le script depuis une session administrateur normale."
  exit 1
fi

section "Identité et configuration"
MODEL_NAME=$(json_get 'SPHardwareDataType.0.machine_name')
MODEL_ID=$(json_get 'SPHardwareDataType.0.machine_model')
MODEL_NUMBER=$(json_get 'SPHardwareDataType.0.model_number')
SERIAL=$(json_get 'SPHardwareDataType.0.serial_number')
CHIP=$(json_get 'SPHardwareDataType.0.chip_type')
PROCESSORS=$(json_get 'SPHardwareDataType.0.number_processors')
GPU_CORES=$(json_get 'SPDisplaysDataType.0.sppci_cores')
OS_VERSION=$(/usr/bin/sw_vers -productVersion 2>/dev/null || echo 'N/D')
OS_BUILD=$(/usr/bin/sw_vers -buildVersion 2>/dev/null || echo 'N/D')
RAM_BYTES=$(/usr/sbin/sysctl -n hw.memsize 2>/dev/null || echo 0)
RAM_GB=$((RAM_BYTES / 1073741824))

info "Modèle          : ${MODEL_NAME:-N/D} (${MODEL_ID:-N/D})"
info "Référence Apple : ${MODEL_NUMBER:-N/D}"
info "Numéro de série : ${SERIAL:-N/D}"
info "macOS           : $OS_VERSION ($OS_BUILD)"
info "CPU             : ${PROCESSORS:-N/D}"

if [ "$CHIP" = "$EXPECTED_CHIP" ]; then
  pass "Puce : $CHIP"
else
  fail "Puce détectée : ${CHIP:-N/D} — attendu : $EXPECTED_CHIP"
fi

if [ "$RAM_GB" -eq "$EXPECTED_RAM_GB" ]; then
  pass "Mémoire physique : ${RAM_GB} Go"
else
  fail "Mémoire physique : ${RAM_GB} Go — attendu : ${EXPECTED_RAM_GB} Go"
fi

if [ -n "$GPU_CORES" ]; then
  if [ -n "$EXPECTED_GPU_CORES" ]; then
    if [ "$GPU_CORES" = "$EXPECTED_GPU_CORES" ]; then
      pass "GPU : ${GPU_CORES} cœurs"
    else
      fail "GPU : ${GPU_CORES} cœurs — attendu : ${EXPECTED_GPU_CORES}"
    fi
  else
    info "GPU             : ${GPU_CORES} cœurs (aucune valeur attendue fournie)"
  fi
else
  warn "Nombre de cœurs GPU non lisible"
fi

section "SSD interne"
INTERNAL_DISK=$(/usr/sbin/diskutil list internal physical 2>/dev/null | awk '/^\/dev\/disk[0-9]+/ { sub("^/dev/", "", $1); print $1; exit }')
if [ -z "$INTERNAL_DISK" ]; then
  fail "Aucun disque physique interne détecté"
else
  info "Disque physique : /dev/$INTERNAL_DISK"
  if /usr/sbin/diskutil info -plist "$INTERNAL_DISK" > "$DISK_PLIST" 2>/dev/null; then
    DISK_SIZE=$(plist_get 'Size')
    DISK_NAME=$(plist_get 'MediaName')
    DISK_SSD=$(plist_get 'SolidState')
    SMART=$(plist_get 'SMARTStatus')
    SSD_USED=$(plist_get 'SMARTDeviceSpecificKeysMayVaryNotGuaranteed.PERCENTAGE_USED')
    MEDIA_ERRORS=$(plist_get 'SMARTDeviceSpecificKeysMayVaryNotGuaranteed.MEDIA_ERRORS_0')
    POWER_HOURS=$(plist_get 'SMARTDeviceSpecificKeysMayVaryNotGuaranteed.POWER_ON_HOURS_0')
    DISK_TB=$(awk -v b="${DISK_SIZE:-0}" 'BEGIN { printf "%.2f", b/1000000000000 }')

    info "Modèle SSD      : ${DISK_NAME:-N/D}"
    info "Capacité brute  : ${DISK_TB} To (${DISK_SIZE:-N/D} octets)"

    LOWER_BOUND=$((EXPECTED_DISK_TB * 950000000000))
    UPPER_BOUND=$((EXPECTED_DISK_TB * 1050000000000))
    if [ -n "$DISK_SIZE" ] && [ "$DISK_SIZE" -ge "$LOWER_BOUND" ] 2>/dev/null && [ "$DISK_SIZE" -le "$UPPER_BOUND" ] 2>/dev/null; then
      pass "Capacité du SSD conforme à ${EXPECTED_DISK_TB} To"
    else
      fail "Capacité du SSD non conforme à ${EXPECTED_DISK_TB} To"
    fi

    if [ "$DISK_SSD" = "true" ]; then
      pass "Le stockage interne est bien un SSD"
    else
      fail "Le stockage interne n'est pas identifié comme SSD"
    fi

    case "$SMART" in
      Verified|Vérifié) pass "État SMART : $SMART" ;;
      '') warn "État SMART indisponible" ;;
      *) fail "État SMART anormal : $SMART" ;;
    esac

    if [ -n "$SSD_USED" ]; then
      info "Usure NVMe déclarée : ${SSD_USED}% (plus bas = mieux)"
      if [ "$SSD_USED" -ge 50 ] 2>/dev/null; then
        warn "Usure SSD élevée : demandez un diagnostic complémentaire"
      elif [ "$SSD_USED" -ge 20 ] 2>/dev/null; then
        warn "Usure SSD notable"
      else
        pass "Usure SSD faible"
      fi
    else
      info "Usure NVMe : non exposée par cette version de macOS"
    fi

    if [ -n "$MEDIA_ERRORS" ]; then
      if [ "$MEDIA_ERRORS" -eq 0 ] 2>/dev/null; then
        pass "Aucune erreur média NVMe déclarée"
      else
        warn "Erreurs média NVMe déclarées : $MEDIA_ERRORS"
      fi
    fi
    [ -z "$POWER_HOURS" ] || info "Heures de fonctionnement SSD : $POWER_HOURS"
  else
    fail "Impossible de lire les informations de /dev/$INTERNAL_DISK"
  fi
fi

section "Batterie"
BATTERY_CYCLES=$(json_get 'SPPowerDataType.0.sppower_battery_health_info.sppower_battery_cycle_count')
BATTERY_HEALTH=$(json_get 'SPPowerDataType.0.sppower_battery_health_info.sppower_battery_health')
BATTERY_CAPACITY_RAW=$(json_get 'SPPowerDataType.0.sppower_battery_health_info.sppower_battery_health_maximum_capacity')
BATTERY_CAPACITY=$(printf '%s' "$BATTERY_CAPACITY_RAW" | tr -cd '0-9')

if [ -n "$BATTERY_CYCLES" ]; then
  if [ "$BATTERY_CYCLES" -lt 800 ] 2>/dev/null; then
    pass "Nombre de cycles : $BATTERY_CYCLES"
  else
    warn "Nombre de cycles élevé : $BATTERY_CYCLES"
  fi
else
  warn "Nombre de cycles non lisible"
fi

case "$BATTERY_HEALTH" in
  Good|Normal|Bonne) pass "État de la batterie : $BATTERY_HEALTH" ;;
  '') warn "État de la batterie non lisible" ;;
  *) warn "État de la batterie : $BATTERY_HEALTH" ;;
esac

if [ -n "$BATTERY_CAPACITY" ]; then
  if [ "$BATTERY_CAPACITY" -ge 85 ] 2>/dev/null; then
    pass "Capacité maximale : ${BATTERY_CAPACITY}%"
  elif [ "$BATTERY_CAPACITY" -ge 80 ] 2>/dev/null; then
    warn "Capacité maximale moyenne : ${BATTERY_CAPACITY}%"
  else
    warn "Capacité maximale faible : ${BATTERY_CAPACITY}% — remplacement à prévoir"
  fi
else
  info "Capacité maximale : non exposée"
fi

section "Verrous et gestion d'entreprise"
ACTIVATION_LOCK=$(json_get 'SPHardwareDataType.0.activation_lock_status')
case "$ACTIVATION_LOCK" in
  activation_lock_disabled) pass "Verrouillage d'activation désactivé" ;;
  activation_lock_enabled) warn "Verrouillage d'activation actuellement activé — le vendeur doit se déconnecter d'iCloud et désactiver Localiser" ;;
  *) warn "État du verrouillage d'activation non déterminé : ${ACTIVATION_LOCK:-N/D}" ;;
esac

PROFILES_OUTPUT=$(/usr/bin/profiles status -type enrollment 2>&1 || true)
if printf '%s\n' "$PROFILES_OUTPUT" | grep -Eiq '(DEP|MDM).*:[[:space:]]*Yes'; then
  fail "Inscription DEP/MDM détectée :"
  while IFS= read -r line; do info "  $line"; done <<EOF
$PROFILES_OUTPUT
EOF
elif printf '%s\n' "$PROFILES_OUTPUT" | grep -Eiq 'DEP.*:[[:space:]]*No' && \
     printf '%s\n' "$PROFILES_OUTPUT" | grep -Eiq 'MDM.*:[[:space:]]*No'; then
  pass "Aucune inscription DEP/MDM active détectée"
else
  warn "Statut DEP/MDM non interprétable automatiquement :"
  while IFS= read -r line; do info "  $line"; done <<EOF
$PROFILES_OUTPUT
EOF
fi

section "Résultat"
if [ "$FAIL_COUNT" -eq 0 ]; then
  emit "${GREEN}${BOLD}Configuration matérielle conforme aux valeurs demandées.${RESET}"
else
  emit "${RED}${BOLD}Attention : $FAIL_COUNT échec(s) détecté(s). N'achetez pas avant clarification.${RESET}"
fi
emit "Contrôles : ${PASS_COUNT} OK, ${WARN_COUNT} avertissement(s), ${FAIL_COUNT} échec(s)."

emit "\n${BOLD}Vérifications manuelles encore obligatoires :${RESET}"
emit "1. Vérifier le numéro de série sur https://checkcoverage.apple.com/"
emit "2. Faire désactiver Localiser et déconnecter le compte Apple du vendeur."
emit "3. Effacer contenu et réglages, puis refaire l'activation avec Internet devant le vendeur."
emit "4. Refuser la machine si “Gestion à distance” ou l'identifiant Apple du vendeur apparaît."
emit "5. Lancer Apple Diagnostics : éteindre, maintenir Power, puis appuyer sur Cmd+D."
emit "6. Tester écran, clavier, Touch ID, caméra, son, Wi-Fi et chaque port."
emit "\nImportant : aucun script exécuté dans macOS ne peut garantir à lui seul l'absence future de MDM/Activation Lock. Le test après effacement et connexion Internet est indispensable."

if [ -n "$REPORT_FILE" ]; then
  emit "Rapport enregistré : $REPORT_FILE"
fi

if [ "$FAIL_COUNT" -gt 0 ]; then
  exit 1
fi
exit 0
