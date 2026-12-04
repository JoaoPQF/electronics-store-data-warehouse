package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.dto.FaturamentoCategoria;
import br.edu.bd2.ecommerce.dto.FaturamentoLoja;
import br.edu.bd2.ecommerce.dto.ProdutoMaisVendido;
import br.edu.bd2.ecommerce.dto.RecebimentoPorForma;
import br.edu.bd2.ecommerce.dto.TotalCliente;
import br.edu.bd2.ecommerce.model.Pedido;
import br.edu.bd2.ecommerce.model.Produto;
import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import jakarta.persistence.EntityManager;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** 11 consultas JPQL (incluindo duas NamedQuery), com recursos do enunciado. */
public final class RelatorioRepository {

    private final EntityManager em;

    public RelatorioRepository(EntityManager em) {
        this.em = em;
    }

    // 01 - NamedQuery, JOIN FETCH e parametros nomeados.
    public List<Pedido> pedidosPorPeriodo(LocalDateTime inicio, LocalDateTime fim) {
        return em.createNamedQuery("Pedido.porPeriodo", Pedido.class)
                .setParameter("inicio", inicio)
                .setParameter("fim", fim)
                .getResultList();
    }

    // 02 - NamedQuery e filtro de categoria.
    public List<Produto> produtosAtivosDaCategoria(Long categoriaId) {
        return em.createNamedQuery("Produto.ativosPorCategoria", Produto.class)
                .setParameter("categoriaId", categoriaId)
                .getResultList();
    }

    // 03 - JOIN e ORDER BY.
    public List<Pedido> pedidosDoCliente(Long clienteId) {
        return em.createQuery(
                        "SELECT p FROM Pedido p JOIN p.cliente c " +
                                "WHERE c.id = :clienteId ORDER BY p.dataHora DESC", Pedido.class)
                .setParameter("clienteId", clienteId)
                .getResultList();
    }

    // 04 - Agregacao por loja, GROUP BY.
    public List<FaturamentoLoja> faturamentoPorLoja() {
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.FaturamentoLoja(" +
                                "l.id, l.nome, SUM(i.valorLiquido)) " +
                                "FROM Pedido p JOIN p.loja l JOIN p.itens i " +
                                "WHERE p.status <> :cancelado " +
                                "GROUP BY l.id, l.nome ORDER BY SUM(i.valorLiquido) DESC",
                        FaturamentoLoja.class)
                .setParameter("cancelado", StatusPedido.CANCELADO)
                .getResultList();
    }

    // 05 - GROUP BY e HAVING.
    public List<TotalCliente> clientesComTotalAcimaDe(BigDecimal minimo) {
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.TotalCliente(" +
                                "c.id, c.nome, SUM(i.valorLiquido)) " +
                                "FROM Pedido p JOIN p.cliente c JOIN p.itens i " +
                                "WHERE p.status <> :cancelado " +
                                "GROUP BY c.id, c.nome " +
                                "HAVING SUM(i.valorLiquido) >= :minimo " +
                                "ORDER BY SUM(i.valorLiquido) DESC",
                        TotalCliente.class)
                .setParameter("cancelado", StatusPedido.CANCELADO)
                .setParameter("minimo", minimo)
                .getResultList();
    }

    // 06 - Subconsulta correlacionada (NOT EXISTS).
    public List<Produto> produtosNuncaIncluidosEmPedidos() {
        return em.createQuery(
                        "SELECT p FROM Produto p WHERE NOT EXISTS (" +
                                "SELECT i.id FROM ItemPedido i WHERE i.produto = p) ORDER BY p.nome",
                        Produto.class)
                .getResultList();
    }

    // 07 - Agregacao, ordenacao e paginacao (setFirstResult/setMaxResults).
    public List<ProdutoMaisVendido> rankingProdutos(int pagina, int tamanho) {
        if (pagina < 0 || tamanho < 1 || tamanho > 100) {
            throw new IllegalArgumentException("Paginacao invalida.");
        }
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.ProdutoMaisVendido(" +
                                "p.id, p.nome, SUM(i.quantidade)) " +
                                "FROM ItemPedido i JOIN i.produto p JOIN i.pedido pedido " +
                                "WHERE pedido.status <> :cancelado " +
                                "GROUP BY p.id, p.nome ORDER BY SUM(i.quantidade) DESC",
                        ProdutoMaisVendido.class)
                .setParameter("cancelado", StatusPedido.CANCELADO)
                .setFirstResult(pagina * tamanho)
                .setMaxResults(tamanho)
                .getResultList();
    }

    // 08 - JOIN por categoria e agregacao.
    public List<FaturamentoCategoria> faturamentoPorCategoria() {
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.FaturamentoCategoria(" +
                                "c.id, c.nome, SUM(i.valorLiquido)) " +
                                "FROM ItemPedido i JOIN i.produto p JOIN p.categoria c JOIN i.pedido pedido " +
                                "WHERE pedido.status <> :cancelado " +
                                "GROUP BY c.id, c.nome ORDER BY SUM(i.valorLiquido) DESC",
                        FaturamentoCategoria.class)
                .setParameter("cancelado", StatusPedido.CANCELADO)
                .getResultList();
    }

    // 09 - Parametro enum.
    public List<Pedido> pedidosPorStatus(StatusPedido status, int limite) {
        return em.createQuery(
                        "SELECT p FROM Pedido p WHERE p.status = :status ORDER BY p.dataHora DESC",
                        Pedido.class)
                .setParameter("status", status)
                .setMaxResults(limite)
                .getResultList();
    }

    // 10 - JOIN FETCH da colecao para evitar N+1 no detalhe.
    public List<Pedido> pedidosComItens(Long pedidoId) {
        return em.createQuery(
                        "SELECT DISTINCT p FROM Pedido p LEFT JOIN FETCH p.itens " +
                                "WHERE p.id = :pedidoId", Pedido.class)
                .setParameter("pedidoId", pedidoId)
                .getResultList();
    }

    // 11 - Agrupamento por meio de pagamento.
    public List<RecebimentoPorForma> recebimentosPorForma() {
        return em.createQuery(
                        "SELECT NEW br.edu.bd2.ecommerce.dto.RecebimentoPorForma(" +
                                "pg.formaPagamento, SUM(pg.valor)) " +
                                "FROM Pedido p JOIN p.pagamento pg " +
                                "WHERE p.status <> :cancelado " +
                                "GROUP BY pg.formaPagamento ORDER BY SUM(pg.valor) DESC",
                        RecebimentoPorForma.class)
                .setParameter("cancelado", StatusPedido.CANCELADO)
                .getResultList();
    }
}
