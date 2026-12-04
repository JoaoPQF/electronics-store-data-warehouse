package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.dto.PedidoResumo;
import br.edu.bd2.ecommerce.model.Pedido;
import jakarta.persistence.EntityManager;

import java.util.List;
import java.util.Optional;

public final class PedidoRepository extends JpaGenericRepository<Pedido> {

    public PedidoRepository(EntityManager em) {
        super(em, Pedido.class);
    }

    public List<PedidoResumo> listarResumos(int pagina, int tamanho) {
        validarPaginacao(pagina, tamanho);
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.PedidoResumo(" +
                                "p.id, p.dataHora, p.status, c.nome, l.nome, SUM(i.valorLiquido)) " +
                                "FROM Pedido p JOIN p.cliente c JOIN p.loja l JOIN p.itens i " +
                                "GROUP BY p.id, p.dataHora, p.status, c.nome, l.nome " +
                                "ORDER BY p.dataHora DESC", PedidoResumo.class)
                .setFirstResult(pagina * tamanho)
                .setMaxResults(tamanho)
                .getResultList();
    }

    public Optional<Pedido> buscarComItens(Long pedidoId) {
        return em.createQuery(
                        "SELECT DISTINCT p FROM Pedido p LEFT JOIN FETCH p.itens " +
                                "WHERE p.id = :pedidoId", Pedido.class)
                .setParameter("pedidoId", pedidoId)
                .getResultStream()
                .findFirst();
    }
}
