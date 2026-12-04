package br.edu.bd2.ecommerce.ui;

import br.edu.bd2.ecommerce.dto.ProdutoResumo;
import br.edu.bd2.ecommerce.service.ProdutoService;

public final class ProdutoMenu {

    private final EntradaConsole entrada;
    private final ProdutoService servico = new ProdutoService();

    public ProdutoMenu(EntradaConsole entrada) {
        this.entrada = entrada;
    }

    public void executar() {
        while (true) {
            System.out.println("\n--- PRODUTOS ---");
            System.out.println("1 - Cadastrar");
            System.out.println("2 - Listar");
            System.out.println("3 - Consultar por ID");
            System.out.println("4 - Atualizar nome e preco");
            System.out.println("5 - Excluir (se nao houver vendas)");
            System.out.println("6 - Desativar produto com historico");
            System.out.println("0 - Voltar");

            try {
                switch (entrada.inteiro("Opcao")) {
                    case 1 -> cadastrar();
                    case 2 -> servico.listar(0, 30).forEach(System.out::println);
                    case 3 -> System.out.println(servico.buscar(entrada.id("ID")));
                    case 4 -> atualizar();
                    case 5 -> excluir();
                    case 6 -> desativar();
                    case 0 -> { return; }
                    default -> System.out.println("Opcao invalida.");
                }
            } catch (RuntimeException erro) {
                System.err.println("Erro: " + erro.getMessage());
            }
        }
    }

    private void cadastrar() {
        System.out.println("Categorias cadastradas:");
        servico.listarCategorias().forEach(System.out::println);
        Long id = servico.cadastrar(
                entrada.texto("SKU"),
                entrada.texto("Nome do produto"),
                entrada.decimal("Preco"),
                entrada.id("ID da categoria")
        );
        System.out.println("Produto criado com ID " + id);
    }

    private void atualizar() {
        Long id = entrada.id("ID do produto");
        ProdutoResumo atual = servico.buscar(id);
        System.out.println("Editando: " + atual);
        servico.atualizar(id, entrada.texto("Novo nome"), entrada.decimal("Novo preco"));
        System.out.println("Produto atualizado.");
    }

    private void excluir() {
        servico.excluir(entrada.id("ID do produto"));
        System.out.println("Produto excluido.");
    }

    private void desativar() {
        servico.desativar(entrada.id("ID do produto"));
        System.out.println("Produto desativado.");
    }
}
