package br.edu.bd2.ecommerce.ui;

import br.edu.bd2.ecommerce.seed.CargaDadosService;
import br.edu.bd2.ecommerce.service.RelatorioService;

/** Ponto de entrada da interface de console solicitada no enunciado. */
public final class ConsoleApp {

    private final EntradaConsole entrada = new EntradaConsole();
    private final ClienteMenu clientes = new ClienteMenu(entrada);
    private final ProdutoMenu produtos = new ProdutoMenu(entrada);
    private final PedidoMenu pedidos = new PedidoMenu(entrada);

    public void executar() {
        while (true) {
            System.out.println("\n=======================================");
            System.out.println("  E-COMMERCE | BANCO DE DADOS II | JPA");
            System.out.println("=======================================");
            System.out.println("1 - Popular banco (primeira execucao)");
            System.out.println("2 - CRUD de clientes");
            System.out.println("3 - CRUD de produtos");
            System.out.println("4 - Pedidos");
            System.out.println("5 - Demonstrar JPQL e Criteria API");
            System.out.println("0 - Sair");

            try {
                switch (entrada.inteiro("Opcao")) {
                    case 1 -> new CargaDadosService().executar();
                    case 2 -> clientes.executar();
                    case 3 -> produtos.executar();
                    case 4 -> pedidos.executar();
                    case 5 -> new RelatorioService().executarDemonstracao()
                            .forEach(System.out::println);
                    case 0 -> { return; }
                    default -> System.out.println("Opcao invalida.");
                }
            } catch (RuntimeException erro) {
                System.err.println("Erro: " + erro.getMessage());
            }
        }
    }
}
