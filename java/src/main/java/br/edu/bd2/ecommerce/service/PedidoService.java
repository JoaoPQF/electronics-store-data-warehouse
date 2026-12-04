package br.edu.bd2.ecommerce.service;

import br.edu.bd2.ecommerce.config.TransacaoJpa;
import br.edu.bd2.ecommerce.dto.LojaResumo;
import br.edu.bd2.ecommerce.dto.NovoItemPedido;
import br.edu.bd2.ecommerce.dto.PedidoResumo;
import br.edu.bd2.ecommerce.model.Cliente;
import br.edu.bd2.ecommerce.model.ItemPedido;
import br.edu.bd2.ecommerce.model.Loja;
import br.edu.bd2.ecommerce.model.Pagamento;
import br.edu.bd2.ecommerce.model.Pedido;
import br.edu.bd2.ecommerce.model.Produto;
import br.edu.bd2.ecommerce.model.enums.FormaPagamento;
import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import br.edu.bd2.ecommerce.repository.ClienteRepository;
import br.edu.bd2.ecommerce.repository.LojaRepository;
import br.edu.bd2.ecommerce.repository.PedidoRepository;
import br.edu.bd2.ecommerce.repository.ProdutoRepository;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Set;

/** Casos de uso para registrar e consultar pedidos. */
public final class PedidoService {

    private static final BigDecimal DESCONTO_PIX = new BigDecimal("0.03");

    public Long criar(Long clienteId, Long lojaId, List<NovoItemPedido> novosItens,
                      FormaPagamento formaPagamento) {
        if (novosItens == null || novosItens.isEmpty() || formaPagamento == null) {
            throw new IllegalArgumentException("Pedido exige itens e forma de pagamento.");
        }

        return TransacaoJpa.executar(em -> {
            Cliente cliente = new ClienteRepository(em).buscarPorId(clienteId)
                    .orElseThrow(() -> new NoSuchElementException("Cliente inexistente."));
            Loja loja = new LojaRepository(em).buscarPorId(lojaId)
                    .orElseThrow(() -> new NoSuchElementException("Loja inexistente."));
            ProdutoRepository produtos = new ProdutoRepository(em);

            Pedido pedido = new Pedido(LocalDateTime.now(), StatusPedido.CRIADO, cliente, loja);
            Set<Long> produtosIncluidos = new HashSet<>();
            BigDecimal taxaDesconto = formaPagamento == FormaPagamento.PIX ? DESCONTO_PIX : BigDecimal.ZERO;

            for (NovoItemPedido novoItem : novosItens) {
                if (novoItem.quantidade() <= 0 || !produtosIncluidos.add(novoItem.produtoId())) {
                    throw new IllegalArgumentException("Quantidade invalida ou produto duplicado.");
                }
                Produto produto = produtos.buscarPorId(novoItem.produtoId())
                        .orElseThrow(() -> new NoSuchElementException("Produto inexistente."));
                if (!produto.isAtivo()) {
                    throw new IllegalStateException("Produto inativo: " + produto.getSku());
                }
                BigDecimal valorBruto = produto.getPreco().multiply(BigDecimal.valueOf(novoItem.quantidade()));
                BigDecimal desconto = valorBruto.multiply(taxaDesconto).setScale(2, RoundingMode.HALF_UP);
                pedido.adicionarItem(new ItemPedido(produto, novoItem.quantidade(), produto.getPreco(), desconto));
            }

            pedido.registrarPagamento(new Pagamento(
                    formaPagamento, pedido.getValorTotal(), LocalDateTime.now()));
            new PedidoRepository(em).salvar(pedido);
            em.flush();
            return pedido.getId();
        });
    }

    public List<LojaResumo> listarLojas() {
        return TransacaoJpa.consultar(em -> new LojaRepository(em).listar(0, 100)
                .stream()
                .map(l -> new LojaResumo(l.getId(), l.getNome(), l.getCanal().name()))
                .toList());
    }

    public PedidoResumo buscar(Long id) {
        return TransacaoJpa.consultar(em -> {
            Pedido pedido = new PedidoRepository(em).buscarComItens(id)
                    .orElseThrow(() -> new NoSuchElementException("Pedido nao encontrado: " + id));
            return new PedidoResumo(pedido.getId(), pedido.getDataHora(), pedido.getStatus(),
                    pedido.getCliente().getNome(), pedido.getLoja().getNome(), pedido.getValorTotal());
        });
    }

    public List<PedidoResumo> listar(int pagina, int tamanho) {
        return TransacaoJpa.consultar(em -> new PedidoRepository(em).listarResumos(pagina, tamanho));
    }
}
