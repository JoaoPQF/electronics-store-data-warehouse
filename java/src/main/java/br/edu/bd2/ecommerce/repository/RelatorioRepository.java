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


public final class RelatorioRepository {

    private final EntityManager em;

    public RelatorioRepository(EntityManager em) {
        this.em = em;
    }

 
    public List<Pedido> pedidosPorPeriodo(LocalDateTime inicio, LocalDateTime fim) {
        return em.createNamedQuery("Pedido.porPeriodo", Pedido.class)
                .setParameter("inicio", inicio)
                .setParameter("fim", fim)
                .getResultList();
    }


    public List<Produto> produtosAtivosDaCategoria(Long categoriaId) {
        return em.createNamedQuery("Produto.ativosPorCategoria", Produto.class)
                .setParameter("categoriaId", categoriaId)
                .getResultList();
    }


    public List<Pedido> pedidosDoCliente(Long clienteId) {
        return em.createQuery(
                        "SELECT p FROM Pedido p JOIN p.cliente c " +
                                "WHERE c.id = :clienteId ORDER BY p.dataHora DESC", Pedido.class)
                .setParameter("clienteId", clienteId)
                .getResultList();
    }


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

 
    public List<Produto> produtosNuncaIncluidosEmPedidos() {
        return em.createQuery(
                        "SELECT p FROM Produto p WHERE NOT EXISTS (" +
                                "SELECT i.id FROM ItemPedido i WHERE i.produto = p) ORDER BY p.nome",
                        Produto.class)
                .getResultList();
    }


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


    public List<Pedido> pedidosPorStatus(StatusPedido status, int limite) {
        return em.createQuery(
                        "SELECT p FROM Pedido p WHERE p.status = :status ORDER BY p.dataHora DESC",
                        Pedido.class)
                .setParameter("status", status)
                .setMaxResults(limite)
                .getResultList();
    }


    public List<Pedido> pedidosComItens(Long pedidoId) {
        return em.createQuery(
                        "SELECT DISTINCT p FROM Pedido p LEFT JOIN FETCH p.itens " +
                                "WHERE p.id = :pedidoId", Pedido.class)
                .setParameter("pedidoId", pedidoId)
                .getResultList();
    }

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
