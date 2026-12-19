# Évaluation 1 — Déploiement de UniShop sur Apache Tomcat

**Auteur :** Kolsi Mahdi — DS Architecture logicielle, application UniShop

| Élément | Version |
|---|---|
| JDK | 17+ (classes compilées en *class file* 61 = Java 17) |
| Serveur | Apache Tomcat **11.0.x** (Jakarta Servlet 6.1, `web.xml` version 6.1) |
| Base | MySQL 8.x (ou `docker compose up -d`) |
| Pilote | `mysql-connector-j-9.4.0.jar` — **absent du WAR fourni**, à placer dans `$CATALINA_HOME/lib` |

## Contenu
```
eval1-deploiement/
├── UniShop/                 code source initial (TP1) — corrections minimales : regex de CommandeServlet, SET NAMES du script SQL
├── UniShop.war.original     WAR distribué (WEB-INF/lib vide, JSP en scriptlets)
├── database/01_create_user.sql   utilisateur MySQL dédié (moindre privilège)
├── docker-compose.yml       MySQL 8.4 initialisé automatiquement
├── scripts/deploy.sh|.ps1   déploiement automatisé (vérifs, pilote, config, déploiement, smoke tests)
├── scripts/test-commande.sh test de bout en bout d'une commande
└── preuves/                 captures prises sur mon PC + logs
```

## Constats principaux (vérifiés sur Tomcat 11.0.30 / JDK 21 / MySQL 8.0)
| # | Problème | Symptôme | Correction |
|---|---|---|---|
| 1 | Pilote MySQL absent du WAR | HTTP 500 `ClassNotFoundException` puis `ExceptionInInitializerError` à chaque requête | jar dans `$CATALINA_HOME/lib` **+ redémarrage** (l'échec du bloc `static` de `DBUtil` est définitif pour le chargeur de classes) |
| 2 | `db.password=CHANGE_ME` | HTTP 500 `Access denied for user 'unishop_user'` | `jar uf` d'un `db.properties` correct |
| 3 | **WAR distribué compilé contre une API Servlet non conforme** | HTTP 500 `NoSuchMethodError: RequestDispatcher.forward(HttpServletRequest, HttpServletResponse)` | reconstruire le WAR : `mvn clean package` |
| 4 | **Source non compilable** | `illegal escape character` (regex e-mail `"\."` dans `CommandeServlet`) | `"^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$"` |
| 5 | Accents corrompus (« Ã©tudes ») | client `mysql` en `latin1` : le script UTF-8 est double-encodé à l'import | `SET NAMES utf8mb4;` en tête du script (ou `mysql --default-character-set=utf8mb4`) |

Le WAR reconstruit embarque JSTL et le pilote (`WEB-INF/lib`) : seul `db.properties` reste à configurer.

## Déploiement manuel (pas à pas)
1. **Base** : `mysql -u root -p < UniShop/database/unishop_db.sql` puis `mysql -u root -p < database/01_create_user.sql`
   (ou `docker compose up -d`).
2. **Pilote JDBC** : copier `mysql-connector-j-9.4.0.jar` dans `$CATALINA_HOME/lib`.
3. **Configuration** : renseigner le mot de passe dans `WEB-INF/classes/db.properties` du WAR :
   ```bash
   mkdir -p WEB-INF/classes && cp db.properties WEB-INF/classes/
   jar uf UniShop.war WEB-INF/classes/db.properties
   ```
   (ou, à partir des sources : modifier `src/main/resources/db.properties` puis `mvn clean package`).
4. **Déploiement** : copier `UniShop.war` dans `$CATALINA_HOME/webapps/`, puis `bin/startup.sh` (`bin\startup.bat` sous Windows).
5. **Vérification** : `http://localhost:8080/UniShop/produits` et `tail -f logs/catalina.out`.

Alternative : console **Tomcat Manager** (`/manager/html`), après avoir déclaré un utilisateur `manager-gui` dans `conf/tomcat-users.xml`.

## Déploiement automatisé
```bash
export CATALINA_HOME=/opt/apache-tomcat-11.0.x DB_PASSWORD='UniShop#2026'
./scripts/deploy.sh            # utilise UniShop/target/UniShop.war ou, à défaut, le WAR original
./scripts/test-commande.sh 2   # commande + contrôle du stock
```

## Preuves (`preuves/`)
Captures prises sur mon PC (Windows, machine MAHDI : JDK 25.0.4.1, Tomcat 11.0.29, MySQL 8.4.11) le 19/12/2026 :
1. terminal : déploiement automatisé et tests (200/404/400, commande #1, stock 40 → 38, « Stock insuffisant »)
2. catalogue · 3. recherche « Accessoires » · 4. détail produit · 5. formulaire de commande
6. confirmation (commande #2) · 7. stock mis à jour (25 → 23) · 8. produit introuvable (404)

`preuves/logs/` : traces des erreurs du WAR distribué (sans pilote, mot de passe `CHANGE_ME`, `NoSuchMethodError`).

L'analyse détaillée des challenges est dans le compte rendu de l'évaluation 1.
