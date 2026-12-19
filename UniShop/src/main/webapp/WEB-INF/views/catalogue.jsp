<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!DOCTYPE html><html lang="fr"><head><meta charset="UTF-8"><title>UniShop - Catalogue</title><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/style.css"></head><body>
<header><a class="brand" href="${pageContext.request.contextPath}/produits">UniShop</a><nav><a href="${pageContext.request.contextPath}/produits">Catalogue</a></nav></header>
<main><h1>Catalogue des produits</h1><form class="search" action="${pageContext.request.contextPath}/recherche" method="get"><label for="q">Rechercher un produit</label><input id="q" name="q" placeholder="Nom ou catégorie"><button type="submit">Rechercher</button></form>
<div class="products"><c:forEach var="p" items="${produits}"><article class="product"><span class="category"><c:out value="${p.categorie}"/></span><h2><c:out value="${p.nom}"/></h2><p><c:out value="${p.description}"/></p><p class="price"><c:out value="${p.prix}"/> TND</p><p>Stock : <c:out value="${p.stock}"/></p><a class="button" href="${pageContext.request.contextPath}/produit?id=${p.id}">Voir le produit</a></article></c:forEach></div>
<c:if test="${empty produits}"><p>Aucun produit dans le catalogue.</p></c:if></main><footer>UniShop — application pédagogique Servlets/JSP/JDBC</footer></body></html>
