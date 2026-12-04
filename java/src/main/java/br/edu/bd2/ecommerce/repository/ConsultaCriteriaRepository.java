package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.model.Cliente;
import br.edu.bd2.ecommerce.model.Pedido;
import br.edu.bd2.ecommerce.model.Produto;
import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import jakarta.persistence.EntityManager;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.function.BiFunction;

/** Tres consultas Criteria API, com filtros opcionais. */
public final class ConsultaCriteriaRepository {

    private final EntityManager em;

    public ConsultaCriteriaRepository(EntityManager em) {
        this.em = em;
    }

    // Criteria 01: todos os filtros sao opcionais e combinados dinamicamente.
    public List<Cliente> pesquisarClientes(String nome, String cidade, String uf) {
        CriteriaBuilder cb = em.getCriteriaBuilder();
        CriteriaQuery<Cliente> consulta = cb.createQuery(Cliente.class);
        Root<Cliente> cliente = consulta.from(Cliente.class);
        consulta.select(cliente)
                .where(filtrosClientes(cb, cliente, nome, cidade, uf))
                .orderBy(cb.asc(cliente.get("nome")));
        return em.createQuery(consulta).setMaxResults(100).getResultList();
    }

    public long contarClientes(String nome, String cidade, String uf) {
        return contar(Cliente.class, (cb, cliente) -> filtrosClientes(cb, cliente, nome, cidade, uf));
    }

    private Predicate[] filtrosClientes(CriteriaBuilder cb, Root<Cliente> cliente,
                                        String nome, String cidade, String uf) {
        List<Predicate> filtros = new ArrayList<>();

        if (nome != null && !nome.isBlank()) {
            filtros.add(cb.like(cb.lower(cliente.get("nome")),
                    "%" + nome.toLowerCase(Locale.ROOT).trim() + "%"));
        }
        if (cidade != null && !cidade.isBlank()) {
            filtros.add(cb.equal(cb.lower(cliente.get("endereco").get("cidade")),
                    cidade.toLowerCase(Locale.ROOT).trim()));
        }
        if (uf != null && !uf.isBlank()) {
            filtros.add(cb.equal(cliente.get("endereco").get("uf"),
                    uf.toUpperCase(Locale.ROOT).trim()));
        }

        return filtros.toArray(Predicate[]::new);
    }

    // Criteria 02: faixa de preco e categoria opcionais.
    public List<Produto> pesquisarProdutos(BigDecimal minimo, BigDecimal maximo, Long categoriaId) {
        CriteriaBuilder cb = em.getCriteriaBuilder();
        CriteriaQuery<Produto> consulta = cb.createQuery(Produto.class);
        Root<Produto> produto = consulta.from(Produto.class);
        consulta.select(produto)
                .where(filtrosProdutos(cb, produto, minimo, maximo, categoriaId))
                .orderBy(cb.asc(produto.<BigDecimal>get("preco")));
        return em.createQuery(consulta).setMaxResults(100).getResultList();
    }

    public long contarProdutos(BigDecimal minimo, BigDecimal maximo, Long categoriaId) {
        return contar(Produto.class, (cb, produto) -> filtrosProdutos(cb, produto, minimo, maximo, categoriaId));
    }

    private Predicate[] filtrosProdutos(CriteriaBuilder cb, Root<Produto> produto,
                                        BigDecimal minimo, BigDecimal maximo, Long categoriaId) {
        List<Predicate> filtros = new ArrayList<>();

        if (minimo != null) {
            filtros.add(cb.greaterThanOrEqualTo(produto.<BigDecimal>get("preco"), minimo));
        }
        if (maximo != null) {
            filtros.add(cb.lessThanOrEqualTo(produto.<BigDecimal>get("preco"), maximo));
        }
        if (categoriaId != null) {
            filtros.add(cb.equal(produto.get("categoria").get("id"), categoriaId));
        }

        return filtros.toArray(Predicate[]::new);
    }

    // Criteria 03: periodo e status, parametros tipados e combinaveis.
    public List<Pedido> pesquisarPedidos(LocalDateTime inicio, LocalDateTime fim,
                                         StatusPedido status) {
        CriteriaBuilder cb = em.getCriteriaBuilder();
        CriteriaQuery<Pedido> consulta = cb.createQuery(Pedido.class);
        Root<Pedido> pedido = consulta.from(Pedido.class);
        consulta.select(pedido)
                .where(filtrosPedidos(cb, pedido, inicio, fim, status))
                .orderBy(cb.desc(pedido.<LocalDateTime>get("dataHora")));
        return em.createQuery(consulta).setMaxResults(100).getResultList();
    }

    public long contarPedidos(LocalDateTime inicio, LocalDateTime fim, StatusPedido status) {
        return contar(Pedido.class, (cb, pedido) -> filtrosPedidos(cb, pedido, inicio, fim, status));
    }

    private Predicate[] filtrosPedidos(CriteriaBuilder cb, Root<Pedido> pedido,
                                       LocalDateTime inicio, LocalDateTime fim, StatusPedido status) {
        List<Predicate> filtros = new ArrayList<>();

        if (inicio != null) {
            filtros.add(cb.greaterThanOrEqualTo(pedido.<LocalDateTime>get("dataHora"), inicio));
        }
        if (fim != null) {
            filtros.add(cb.lessThanOrEqualTo(pedido.<LocalDateTime>get("dataHora"), fim));
        }
        if (status != null) {
            filtros.add(cb.equal(pedido.get("status"), status));
        }

        return filtros.toArray(Predicate[]::new);
    }

    private <T> long contar(Class<T> entidade, BiFunction<CriteriaBuilder, Root<T>, Predicate[]> filtros) {
        CriteriaBuilder cb = em.getCriteriaBuilder();
        CriteriaQuery<Long> consulta = cb.createQuery(Long.class);
        Root<T> raiz = consulta.from(entidade);
        consulta.select(cb.count(raiz)).where(filtros.apply(cb, raiz));
        return em.createQuery(consulta).getSingleResult();
    }
}
