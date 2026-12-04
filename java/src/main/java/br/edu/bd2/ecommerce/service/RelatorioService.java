package br.edu.bd2.ecommerce.service;

import br.edu.bd2.ecommerce.config.TransacaoJpa;
import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import br.edu.bd2.ecommerce.repository.ConsultaCriteriaRepository;
import br.edu.bd2.ecommerce.repository.RelatorioRepository;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

/** Executa as 11 consultas JPQL e as 3 consultas Criteria com parametros demonstrativos. */
public final class RelatorioService {

    public List<String> executarDemonstracao() {
        return TransacaoJpa.consultar(em -> {
            RelatorioRepository jpql = new RelatorioRepository(em);
            ConsultaCriteriaRepository criteria = new ConsultaCriteriaRepository(em);
            List<String> resultado = new ArrayList<>();

            LocalDateTime inicio = LocalDateTime.of(2025, 1, 1, 0, 0);
            // As consultas usam fim inclusivo e o PostgreSQL armazena ate microssegundos.
            LocalDateTime fim = inicio.plusYears(1).minus(1, ChronoUnit.MICROS);

            resultado.add("JPQL 01 - Pedidos em 2025: " + jpql.pedidosPorPeriodo(inicio, fim).size());
            resultado.add("JPQL 02 - Produtos ativos da categoria 1: " +
                    jpql.produtosAtivosDaCategoria(1L).size());
            resultado.add("JPQL 03 - Pedidos do cliente 1: " + jpql.pedidosDoCliente(1L).size());
            resultado.add("JPQL 04 - Faturamento por loja: " + jpql.faturamentoPorLoja());
            resultado.add("JPQL 05 - Clientes acima de R$ 1.000: " +
                    jpql.clientesComTotalAcimaDe(new BigDecimal("1000.00")).stream().limit(10).toList());
            resultado.add("JPQL 06 - Produtos nunca pedidos: " +
                    jpql.produtosNuncaIncluidosEmPedidos().size());
            resultado.add("JPQL 07 - Top 10 produtos: " + jpql.rankingProdutos(0, 10));
            resultado.add("JPQL 08 - Faturamento por categoria: " + jpql.faturamentoPorCategoria());
            resultado.add("JPQL 09 - Ultimos 10 pedidos entregues: " +
                    jpql.pedidosPorStatus(StatusPedido.ENTREGUE, 10).size());
            resultado.add("JPQL 10 - Pedido 1 com itens via JOIN FETCH: " +
                    jpql.pedidosComItens(1L).stream().map(p -> p.getItens().size()).toList());
            resultado.add("JPQL 11 - Recebimentos por forma: " + jpql.recebimentosPorForma());

            resultado.add("Criteria 01 - Clientes em Salvador: " +
                    criteria.contarClientes(null, "Salvador", "BA"));
            resultado.add("Criteria 02 - Produtos entre R$ 100 e R$ 500: " +
                    criteria.contarProdutos(new BigDecimal("100"), new BigDecimal("500"), null));
            resultado.add("Criteria 03 - Pedidos entregues em 2025: " +
                    criteria.contarPedidos(inicio, fim, StatusPedido.ENTREGUE));

            return resultado;
        });
    }
}
