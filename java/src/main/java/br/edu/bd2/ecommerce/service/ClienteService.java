package br.edu.bd2.ecommerce.service;

import br.edu.bd2.ecommerce.config.TransacaoJpa;
import br.edu.bd2.ecommerce.dto.ClienteResumo;
import br.edu.bd2.ecommerce.model.Cliente;
import br.edu.bd2.ecommerce.model.Endereco;
import br.edu.bd2.ecommerce.model.PerfilCliente;
import br.edu.bd2.ecommerce.repository.ClienteRepository;

import java.util.List;
import java.util.NoSuchElementException;

/** Regras de negocio do cadastro de clientes. */
public final class ClienteService {

    public Long cadastrar(String nome, String email, String cpf, Endereco endereco, String telefone) {
        return TransacaoJpa.executar(em -> {
            ClienteRepository repositorio = new ClienteRepository(em);
            if (repositorio.buscarPorEmail(email).isPresent() || repositorio.cpfJaCadastrado(cpf)) {
                throw new IllegalArgumentException("Email ou CPF ja cadastrado.");
            }

            Cliente cliente = new Cliente(nome, email, endereco, cpf);
            cliente.definirPerfil(new PerfilCliente(telefone, false));
            repositorio.salvar(cliente);
            em.flush();
            return cliente.getId();
        });
    }

    public List<ClienteResumo> listar(int pagina, int tamanho) {
        return TransacaoJpa.consultar(em -> new ClienteRepository(em)
                .listar(pagina, tamanho)
                .stream()
                .map(ClienteService::resumir)
                .toList());
    }

    public ClienteResumo buscar(Long id) {
        return TransacaoJpa.consultar(em -> resumir(new ClienteRepository(em)
                .buscarPorId(id)
                .orElseThrow(() -> new NoSuchElementException("Cliente nao encontrado: " + id))));
    }

    public void atualizar(Long id, String nome, String email, Endereco endereco) {
        TransacaoJpa.executar(em -> {
            ClienteRepository repositorio = new ClienteRepository(em);
            Cliente cliente = repositorio.buscarPorId(id)
                    .orElseThrow(() -> new NoSuchElementException("Cliente nao encontrado: " + id));
            repositorio.buscarPorEmail(email)
                    .filter(outro -> !outro.getId().equals(id))
                    .ifPresent(outro -> {
                        throw new IllegalArgumentException("Email pertence a outro cliente.");
                    });
            cliente.alterarDados(nome, email, endereco);
            // O cliente ja esta managed: dirty checking substitui UPDATE manual.
            return null;
        });
    }

    public void excluir(Long id) {
        TransacaoJpa.executar(em -> {
            ClienteRepository repositorio = new ClienteRepository(em);
            Cliente cliente = repositorio.buscarPorId(id)
                    .orElseThrow(() -> new NoSuchElementException("Cliente nao encontrado: " + id));
            if (repositorio.contarPedidos(id) > 0) {
                throw new IllegalStateException("Cliente possui pedidos e nao pode ser excluido.");
            }
            repositorio.excluir(cliente);
            return null;
        });
    }

    private static ClienteResumo resumir(Cliente cliente) {
        return new ClienteResumo(cliente.getId(), cliente.getNome(), cliente.getEmail(),
                cliente.getCpf(), cliente.getEndereco().getCidade());
    }
}
