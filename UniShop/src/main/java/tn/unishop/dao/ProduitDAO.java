package tn.unishop.dao;

import tn.unishop.model.Produit;
import tn.unishop.util.DBUtil;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class ProduitDAO {
    private static final String SELECT = "SELECT id, nom, description, prix, categorie, stock FROM Produit";

    public List<Produit> lister() throws SQLException {
        List<Produit> produits = new ArrayList<>();
        try (Connection c = DBUtil.getConnection(); PreparedStatement ps = c.prepareStatement(SELECT + " ORDER BY nom"); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) produits.add(map(rs));
        }
        return produits;
    }

    public List<Produit> rechercher(String terme) throws SQLException {
        List<Produit> produits = new ArrayList<>();
        String sql = SELECT + " WHERE nom LIKE ? OR categorie LIKE ? ORDER BY nom";
        try (Connection c = DBUtil.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            String pattern = "%" + terme.trim() + "%";
            ps.setString(1, pattern); ps.setString(2, pattern);
            try (ResultSet rs = ps.executeQuery()) { while (rs.next()) produits.add(map(rs)); }
        }
        return produits;
    }

    public Optional<Produit> trouverParId(int id) throws SQLException {
        try (Connection c = DBUtil.getConnection(); PreparedStatement ps = c.prepareStatement(SELECT + " WHERE id = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? Optional.of(map(rs)) : Optional.empty(); }
        }
    }

    private Produit map(ResultSet rs) throws SQLException {
        return new Produit(rs.getInt("id"), rs.getString("nom"), rs.getString("description"), rs.getBigDecimal("prix"), rs.getString("categorie"), rs.getInt("stock"));
    }
}
