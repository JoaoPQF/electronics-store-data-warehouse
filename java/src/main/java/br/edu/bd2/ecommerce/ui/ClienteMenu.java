package br.edu.bd2.ecommerce.ui;

import br.edu.bd2.ecommerce.dto.ClienteResumo;
import br.edu.bd2.ecommerce.model.Endereco;
import br.edu.bd2.ecommerce.service.ClienteService;

public final class ClienteMenu {

    private final EntradaConsole entrada;
    private final ClienteService servico = new ClienteService();

    public ClienteMenu(EntradaConsole entrada) {
        this.entrada = entrada;
    }

    public void executar() {
        while (true) {
            System.out.println("\n--- CLIENTES ---");
            System.out.println("1 - Cadastrar");
            System.out.println("2 - Listar");
            System.out.println("3 - Consultar por ID");
            System.out.println("4 - Atualizar");
            System.out.println("5 - Excluir");
            System.out.println("0 - Voltar");

            try {
                switch (entrada.inteiro("Opcao")) {
                    case 1 -> cadastrar();
                    case 2 -> servico.listar(0, 30).forEach(System.out::println);
                    case 3 -> System.out.println(servico.buscar(entrada.id("ID")));
                    case 4 -> atualizar();
                    case 5 -> excluir();
                    case 0 -> { return; }
                    default -> System.out.println("Opcao invalida.");
                }
            } catch (RuntimeException erro) {
                System.err.println("Erro: " + erro.getMessage());
            }
        }
    }

    private void cadastrar() {
        String nome = entrada.texto("Nome");
        String email = entrada.texto("Email");
        String cpf = entrada.texto("CPF (11 digitos)");
        Endereco endereco = lerEndereco();
        String telefone = entrada.texto("Telefone");
        Long id = servico.cadastrar(nome, email, cpf, endereco, telefone);
        System.out.println("Cliente criado com ID " + id);
    }

    private void atualizar() {
        Long id = entrada.id("ID do cliente");
        ClienteResumo atual = servico.buscar(id);
        System.out.println("Editando: " + atual);
        String nome = entrada.texto("Novo nome");
        String email = entrada.texto("Novo email");
        servico.atualizar(id, nome, email, lerEndereco());
        System.out.println("Cliente atualizado.");
    }

    private void excluir() {
        Long id = entrada.id("ID do cliente");
        servico.excluir(id);
        System.out.println("Cliente excluido.");
    }

    private Endereco lerEndereco() {
        String rua = entrada.texto("Logradouro");
        String cidade = entrada.texto("Cidade");
        String uf = entrada.texto("UF");
        return new Endereco(rua, cidade, uf);
    }
}
