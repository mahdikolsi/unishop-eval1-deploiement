package tn.unishop.web;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import tn.unishop.dao.CommandeDAO;
import tn.unishop.dao.ProduitDAO;
import java.io.IOException;
import java.sql.SQLException;

@WebServlet("/commande")
public class CommandeServlet extends HttpServlet {
    private final ProduitDAO produitDAO = new ProduitDAO();
    private final CommandeDAO commandeDAO = new CommandeDAO();

    @Override protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            int id = Integer.parseInt(request.getParameter("id"));
            var produit = produitDAO.trouverParId(id);
            if (produit.isEmpty()) { response.sendError(HttpServletResponse.SC_NOT_FOUND, "Produit introuvable."); return; }
            request.setAttribute("produit", produit.get());
            request.getRequestDispatcher("/WEB-INF/views/commande.jsp").forward(request, response);
        } catch (NumberFormatException e) { response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Identifiant invalide."); }
          catch (SQLException e) { throw new ServletException("Impossible d'ouvrir le formulaire de commande.", e); }
    }

    @Override protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        String nom = request.getParameter("nom");
        String email = request.getParameter("email");
        try {
            int produitId = Integer.parseInt(request.getParameter("produitId"));
            int quantite = Integer.parseInt(request.getParameter("quantite"));
            if (nom == null || nom.isBlank() || email == null || !email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
                request.setAttribute("erreur", "Veuillez saisir un nom et une adresse e-mail valide.");
                request.setAttribute("produit", produitDAO.trouverParId(produitId).orElse(null));
                request.getRequestDispatcher("/WEB-INF/views/commande.jsp").forward(request, response); return;
            }
            int commandeId = commandeDAO.enregistrer(nom, email, produitId, quantite);
            request.setAttribute("commandeId", commandeId);
            request.setAttribute("nomClient", nom.trim());
            request.getRequestDispatcher("/WEB-INF/views/confirmation.jsp").forward(request, response);
        } catch (NumberFormatException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Identifiant ou quantité invalide.");
        } catch (IllegalArgumentException | SQLException e) {
            request.setAttribute("erreur", e.getMessage());
            try {
                int produitId = Integer.parseInt(request.getParameter("produitId"));
                request.setAttribute("produit", produitDAO.trouverParId(produitId).orElse(null));
                request.getRequestDispatcher("/WEB-INF/views/commande.jsp").forward(request, response);
            } catch (SQLException | NumberFormatException nested) { throw new ServletException("Impossible de traiter la commande.", nested); }
        }
    }
}
