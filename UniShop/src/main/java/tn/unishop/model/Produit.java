package tn.unishop.model;

import java.math.BigDecimal;

public class Produit {
    private int id;
    private String nom;
    private String description;
    private BigDecimal prix;
    private String categorie;
    private int stock;

    public Produit() { }
    public Produit(int id, String nom, String description, BigDecimal prix, String categorie, int stock) {
        this.id = id; this.nom = nom; this.description = description; this.prix = prix; this.categorie = categorie; this.stock = stock;
    }
    public int getId() { return id; }
    public void setId(int id) { this.id = id; }
    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public BigDecimal getPrix() { return prix; }
    public void setPrix(BigDecimal prix) { this.prix = prix; }
    public String getCategorie() { return categorie; }
    public void setCategorie(String categorie) { this.categorie = categorie; }
    public int getStock() { return stock; }
    public void setStock(int stock) { this.stock = stock; }
}
