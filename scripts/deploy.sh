#!/usr/bin/env bash
# ============================================================
# UniShop - Évaluation 1 : déploiement automatisé sur Apache Tomcat 11 (Linux / macOS)
#
# Usage :
#   export CATALINA_HOME=/opt/apache-tomcat-11.0.x
#   export DB_PASSWORD='UniShop#2026'          # mot de passe de unishop_user
#   ./scripts/deploy.sh [chemin/vers/UniShop.war]
#
# Variables optionnelles : DB_URL, DB_USER, MYSQL_DRIVER_JAR, TOMCAT_PORT
# ============================================================
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
WAR_SRC="${1:-$HERE/UniShop/target/UniShop.war}"
[ -f "$WAR_SRC" ] || WAR_SRC="$HERE/UniShop.war.original"

: "${CATALINA_HOME:?Définir CATALINA_HOME - dossier racine de Tomcat}"
: "${DB_PASSWORD:?Définir DB_PASSWORD (mot de passe MySQL de unishop_user)}"
DB_URL="${DB_URL:-jdbc:mysql://localhost:3306/unishop_db?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true}"
DB_USER="${DB_USER:-unishop_user}"
TOMCAT_PORT="${TOMCAT_PORT:-8080}"
DRIVER_VERSION="9.4.0"
DRIVER_JAR="${MYSQL_DRIVER_JAR:-}"

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
fail() { printf '\033[1;31mERREUR : %s\033[0m\n' "$*" >&2; exit 1; }

step "1. Vérification de l'environnement d'exécution"
command -v java >/dev/null || fail "Java introuvable (JDK 17+ requis)."
JAVA_MAJOR=$(java -version 2>&1 | awk -F'"' '/version/ {print $2}' | cut -d. -f1)
[ "$JAVA_MAJOR" -ge 17 ] || fail "Java $JAVA_MAJOR détecté : les classes sont compilées pour Java 17 (class file 61)."
echo "Java $JAVA_MAJOR OK"
[ -x "$CATALINA_HOME/bin/catalina.sh" ] || fail "Tomcat introuvable dans $CATALINA_HOME"
"$CATALINA_HOME/bin/version.sh" | grep -E "Server version|JVM Version" || true
"$CATALINA_HOME/bin/version.sh" | grep -q "Apache Tomcat/1[01]\." \
  || echo "ATTENTION : Tomcat 10.1+ requis (packages jakarta.*). Tomcat 11 recommandé."

step "2. Pilote JDBC MySQL dans \$CATALINA_HOME/lib (absent du WAR fourni)"
if ls "$CATALINA_HOME"/lib/mysql-connector-j-*.jar >/dev/null 2>&1; then
  echo "Pilote déjà présent : $(ls "$CATALINA_HOME"/lib/mysql-connector-j-*.jar)"
else
  if [ -z "$DRIVER_JAR" ]; then
    DRIVER_JAR="/tmp/mysql-connector-j-$DRIVER_VERSION.jar"
    echo "Téléchargement de mysql-connector-j $DRIVER_VERSION depuis Maven Central..."
    curl -fsSL -o "$DRIVER_JAR" \
      "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/$DRIVER_VERSION/mysql-connector-j-$DRIVER_VERSION.jar"
  fi
  cp "$DRIVER_JAR" "$CATALINA_HOME/lib/"
  echo "Pilote copié."
fi

step "3. Test de la connexion MySQL (port 3306)"
if command -v mysql >/dev/null; then
  MYSQL_PWD="$DB_PASSWORD" mysql -u "$DB_USER" -h 127.0.0.1 -e "SELECT COUNT(*) AS produits FROM unishop_db.Produit;" \
    || fail "Connexion MySQL impossible : vérifier le service, l'utilisateur et le mot de passe."
else
  (exec 3<>/dev/tcp/127.0.0.1/3306) 2>/dev/null && echo "Port 3306 ouvert" || fail "MySQL n'écoute pas sur 3306."
fi

step "4. Configuration : injection de db.properties dans une copie du WAR"
WORK="$(mktemp -d)"
cp "$WAR_SRC" "$WORK/UniShop.war"
mkdir -p "$WORK/WEB-INF/classes"
cat > "$WORK/WEB-INF/classes/db.properties" <<EOF
db.url=$DB_URL
db.user=$DB_USER
db.password=$DB_PASSWORD
EOF
(cd "$WORK" && jar uf UniShop.war WEB-INF/classes/db.properties)
echo "WAR configuré : $WORK/UniShop.war"

step "5. Arrêt de Tomcat et nettoyage de l'ancien déploiement"
if (exec 3<>/dev/tcp/127.0.0.1/"$TOMCAT_PORT") 2>/dev/null; then
  "$CATALINA_HOME/bin/shutdown.sh" || true
  sleep 5
fi
rm -rf "$CATALINA_HOME/webapps/UniShop" "$CATALINA_HOME/webapps/UniShop.war" "$CATALINA_HOME/work/Catalina/localhost/UniShop"

step "6. Déploiement et démarrage"
cp "$WORK/UniShop.war" "$CATALINA_HOME/webapps/UniShop.war"
"$CATALINA_HOME/bin/startup.sh"

step "7. Vérification (smoke tests)"
BASE="http://localhost:$TOMCAT_PORT/UniShop"
for i in $(seq 1 30); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$BASE/produits" || true)
  [ "$code" = "200" ] && break
  sleep 2
done
for path in "/produits" "/recherche?q=Accessoires" "/produit?id=1" "/commande?id=1" "/produit?id=999" "/produit?id=abc"; do
  printf '%-28s -> HTTP %s\n' "$path" "$(curl -s -o /dev/null -w '%{http_code}' "$BASE$path")"
done
echo
echo "Ouvrir : $BASE/produits"
echo "Logs   : tail -f $CATALINA_HOME/logs/catalina.out   (et localhost.$(date +%F).log)"
