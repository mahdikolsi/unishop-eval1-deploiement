package tn.unishop.dao;

import tn.unishop.util.DBUtil;
import java.math.BigDecimal;
import java.sql.*;

public class CommandeDAO {
    /** Enregistre client, commande et ligne, puis décrémente le stock dans une transaction. */
    public int enregistrer(String nom, String email, int produitId, int quantite) throws SQLException {
        if (quantite < 1) throw new IllegalArgumentException("La quantité doit être supérieure à zéro.");
        try (Connection c = DBUtil.getConnection()) {
            c.setAutoCommit(false);
            try {
                BigDecimal prix;
                try (PreparedStatement ps = c.prepareStatement("SELECT prix, stock FROM Produit WHERE id = ? FOR UPDATE")) {
                    ps.setInt(1, produitId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new SQLException("Produit introuvable.");
                        prix = rs.getBigDecimal("prix");
                        if (rs.getInt("stock") < quantite) throw new SQLException("Stock insuffisant pour la quantité demandée.");
                    }
                }
                int clientId;
                try (PreparedStatement ps = c.prepareStatement("INSERT INTO Client(nom,email) VALUES (?,?)", Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, nom.trim()); ps.setString(2, email.trim()); ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) { if (!keys.next()) throw new SQLException("ID client non généré."); clientId = keys.getInt(1); }
                }
                BigDecimal total = prix.multiply(BigDecimal.valueOf(quantite));
                int commandeId;
                try (PreparedStatement ps = c.prepareStatement("INSERT INTO Commande(client_id, montant_total) VALUES (?,?)", Statement.RETURN_GENERATED_KEYS)) {
                    ps.setInt(1, clientId); ps.setBigDecimal(2, total); ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) { if (!keys.next()) throw new SQLException("ID commande non généré."); commandeId = keys.getInt(1); }
                }
                try (PreparedStatement ps = c.prepareStatement("INSERT INTO LigneCommande(commande_id, produit_id, quantite, prix_unitaire) VALUES (?,?,?,?)")) {
                    ps.setInt(1, commandeId); ps.setInt(2, produitId); ps.setInt(3, quantite); ps.setBigDecimal(4, prix); ps.executeUpdate();
                }
                try (PreparedStatement ps = c.prepareStatement("UPDATE Produit SET stock = stock - ? WHERE id = ? AND stock >= ?")) {
                    ps.setInt(1, quantite); ps.setInt(2, produitId); ps.setInt(3, quantite);
                    if (ps.executeUpdate() != 1) throw new SQLException("Le stock a changé. Veuillez réessayer.");
                }
                c.commit();
                return commandeId;
            } catch (SQLException | RuntimeException e) {
                try { c.rollback(); } catch (SQLException rollbackError) { e.addSuppressed(rollbackError); }
                throw e;
            } finally {
                try { c.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
    }
}
