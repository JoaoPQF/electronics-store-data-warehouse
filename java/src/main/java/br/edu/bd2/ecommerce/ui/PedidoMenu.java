package br.edu.bd2.ecommerce.ui;

import br.edu.bd2.ecommerce.dto.NovoItemPedido;
import br.edu.bd2.ecommerce.model.enums.FormaPagamento;
import br.edu.bd2.ecommerce.service.ClienteService;
import br.edu.bd2.ecommerce.service.PedidoService;
import br.edu.bd2.ecommerce.service.ProdutoService;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public final class PedidoMenu {

    private final EntradaConsole entrada;
    private final PedidoService servico = new PedidoService();

    public PedidoMenu(EntradaConsole entrada) {
        this.entrada = entrada;
    }

    public void executar() {
        while (true) {
            System.out.println("\n--- PEDIDOS ---");
            System.out.println("1 - Registrar novo pedido");
            System.out.println("2 - Listar ultimos pedidos");
            System.out.println("3 - Consultar pedido");
            System.out.println("0 - Voltar");

            try {
                switch (entrada.inteiro("Opcao")) {
                    case 1 -> criarPedido();
                    case 2 -> servico.listar(0, 20).forEach(System.out::println);
                    case 3 -> System.out.println(servico.buscar(entrada.id("ID do pedido")));
                    case 0 -> { return; }
                    default -> System.out.println("Opcao invalida.");
                }
            } catch (RuntimeException erro) {
                System.err.println("Erro: " + erro.getMessage());
            }
        }
    }

    private void criarPedido() {
        System.out.println("Clientes (primeiros 10):");
        new ClienteService().listar(0, 10).forEach(System.out::println);
        Long clienteId = entrada.id("ID do cliente");

        System.out.println("Lojas:");
        servico.listarLojas().forEach(System.out::println);
        Long lojaId = entrada.id("ID da loja");

        System.out.println("Produtos (primeiros 20):");
        new ProdutoService().listar(0, 20).forEach(System.out::println);
        int quantidadeItens = entrada.inteiro("Quantidade de produtos diferentes");
        if (quantidadeItens < 1 || quantidadeItens > 100) {
            throw new IllegalArgumentException("Informe entre 1 e 100 produtos.");
        }

        List<NovoItemPedido> itens = new ArrayList<>();
        for (int i = 0; i < quantidadeItens; i++) {
            Long produtoId = entrada.id("ID do produto " + (i + 1));
            int quantidade = entrada.inteiro("Quantidade");
            itens.add(new NovoItemPedido(produtoId, quantidade));
        }

        System.out.println("Formas de pagamento: PIX, CARTAO_CREDITO, CARTAO_DEBITO, BOLETO");
        FormaPagamento forma = FormaPagamento.valueOf(
                entrada.texto("Forma").toUpperCase(Locale.ROOT));
        Long id = servico.criar(clienteId, lojaId, itens, forma);
        System.out.println("Pedido criado com ID " + id + ": " + servico.buscar(id));
    }
}
