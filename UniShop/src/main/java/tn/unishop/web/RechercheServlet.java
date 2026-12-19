package tn.unishop.web;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import tn.unishop.dao.ProduitDAO;
import java.io.IOException;
import java.sql.SQLException;

@WebServlet("/recherche")
public class RechercheServlet extends HttpServlet {
    private final ProduitDAO produitDAO = new ProduitDAO();
    @Override protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String q = request.getParameter("q");
        if (q == null) q = "";
        try {
            request.setAttribute("terme", q);
            request.setAttribute("produits", produitDAO.rechercher(q));
            request.getRequestDispatcher("/WEB-INF/views/recherche.jsp").forward(request, response);
        } catch (SQLException e) { throw new ServletException("La recherche a échoué.", e); }
    }
}
