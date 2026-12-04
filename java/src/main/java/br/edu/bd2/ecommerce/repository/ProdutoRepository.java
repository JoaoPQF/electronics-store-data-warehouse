package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.model.Produto;
import jakarta.persistence.EntityManager;

import java.util.Optional;

public final class ProdutoRepository extends JpaGenericRepository<Produto> {

    public ProdutoRepository(EntityManager em) {
        super(em, Produto.class);
    }

    public Optional<Produto> buscarPorSku(String sku) {
        return em.createQuery("SELECT p FROM Produto p WHERE p.sku = :sku", Produto.class)
                .setParameter("sku", sku.trim().toUpperCase())
                .getResultStream()
                .findFirst();
    }

    public long contarItensEmPedidos(Long produtoId) {
        return em.createQuery(
                        "SELECT COUNT(i) FROM ItemPedido i WHERE i.produto.id = :produtoId", Long.class)
                .setParameter("produtoId", produtoId)
                .getSingleResult();
    }
}
