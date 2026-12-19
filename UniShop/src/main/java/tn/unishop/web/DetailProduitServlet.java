package tn.unishop.web;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import tn.unishop.dao.ProduitDAO;
import tn.unishop.model.Produit;
import java.io.IOException;
import java.sql.SQLException;
import java.util.Optional;

@WebServlet("/produit")
public class DetailProduitServlet extends HttpServlet {
    private final ProduitDAO produitDAO = new ProduitDAO();
    @Override protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            int id = Integer.parseInt(request.getParameter("id"));
            Optional<Produit> produit = produitDAO.trouverParId(id);
            if (produit.isEmpty()) { response.sendError(HttpServletResponse.SC_NOT_FOUND, "Produit introuvable."); return; }
            request.setAttribute("produit", produit.get());
            request.getRequestDispatcher("/WEB-INF/views/detailProduit.jsp").forward(request, response);
        } catch (NumberFormatException e) { response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Identifiant invalide."); }
          catch (SQLException e) { throw new ServletException("Impossible de charger le produit.", e); }
    }
}
