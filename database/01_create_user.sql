-- ============================================================
-- UniShop - Évaluation 1 : création d'un utilisateur MySQL dédié
-- À exécuter APRÈS unishop_db.sql, avec un compte administrateur.
--   mysql -u root -p < database/unishop_db.sql
--   mysql -u root -p < database/01_create_user.sql
-- Remplacer le mot de passe avant exécution (et dans db.properties).
-- ============================================================

CREATE USER IF NOT EXISTS 'unishop_user'@'localhost' IDENTIFIED BY 'UniShop#2026';
CREATE USER IF NOT EXISTS 'unishop_user'@'%'         IDENTIFIED BY 'UniShop#2026';

-- Principe du moindre privilège : uniquement les droits utilisés par l'application
GRANT SELECT, INSERT, UPDATE ON unishop_db.* TO 'unishop_user'@'localhost';
GRANT SELECT, INSERT, UPDATE ON unishop_db.* TO 'unishop_user'@'%';
FLUSH PRIVILEGES;

-- Vérification
SHOW GRANTS FOR 'unishop_user'@'localhost';
SELECT id, nom, prix, stock FROM unishop_db.Produit;
