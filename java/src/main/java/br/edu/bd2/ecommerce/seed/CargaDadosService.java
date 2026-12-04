package br.edu.bd2.ecommerce.seed;

import br.edu.bd2.ecommerce.config.TransacaoJpa;
import br.edu.bd2.ecommerce.model.Categoria;
import br.edu.bd2.ecommerce.model.Cliente;
import br.edu.bd2.ecommerce.model.Endereco;
import br.edu.bd2.ecommerce.model.Funcionario;
import br.edu.bd2.ecommerce.model.ItemPedido;
import br.edu.bd2.ecommerce.model.Loja;
import br.edu.bd2.ecommerce.model.Pagamento;
import br.edu.bd2.ecommerce.model.Pedido;
import br.edu.bd2.ecommerce.model.PerfilCliente;
import br.edu.bd2.ecommerce.model.Produto;
import br.edu.bd2.ecommerce.repository.CategoriaRepository;
import br.edu.bd2.ecommerce.repository.ClienteRepository;
import br.edu.bd2.ecommerce.repository.LojaRepository;
import br.edu.bd2.ecommerce.repository.PedidoRepository;
import br.edu.bd2.ecommerce.repository.ProdutoRepository;
import br.edu.bd2.ecommerce.seed.GeradorDados.ClienteDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.FuncionarioDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.ItemDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.LojaDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.Massa;
import br.edu.bd2.ecommerce.seed.GeradorDados.PedidoDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.ProdutoDado;
import jakarta.persistence.EntityManager;

import java.util.ArrayList;
import java.util.List;

/**
 * Persiste, via JPA, a massa deterministica produzida por {@link GeradorDados}:
 * 220 clientes, 100 produtos, 10 categorias, 5 lojas (+5 funcionarios) e 2.300 pedidos
 * entre 01/01/2024 e 31/10/2026. So roda em base vazia.
 *
 * <p>A ordem de persistencia (lojas, categorias, produtos, clientes, funcionarios, pedidos)
 * determina os IDs IDENTITY e precisa ser a mesma de {@link ExportadorSql}.</p>
 */
public final class CargaDadosService {

    private static final int TAMANHO_LOTE = 100;

    public void executar() {
        verificarBaseVazia();
        Massa massa = GeradorDados.gerar();
        criarCadastros(massa);

        Referencias referencias = carregarReferencias();
        List<PedidoDado> pedidos = massa.pedidos();
        for (int inicio = 0; inicio < pedidos.size(); inicio += TAMANHO_LOTE) {
            List<PedidoDado> lote = pedidos.subList(inicio, Math.min(inicio + TAMANHO_LOTE, pedidos.size()));
            TransacaoJpa.executar(em -> {
                persistirLote(em, referencias, lote);
                em.flush();
                em.clear();
                return null;
            });
            System.out.printf("Pedidos gerados: %d / %d%n", inicio + lote.size(), pedidos.size());
        }

        System.out.printf("Carga concluida: %d clientes, %d produtos, %d lojas e %d pedidos.%n",
                massa.clientes().size(), massa.produtos().size(), massa.lojas().size(), pedidos.size());
    }

    private void verificarBaseVazia() {
        TransacaoJpa.consultar(em -> {
            long clientes = new ClienteRepository(em).contar();
            long produtos = new ProdutoRepository(em).contar();
            long pedidos = new PedidoRepository(em).contar();
            long lojas = new LojaRepository(em).contar();
            long categorias = new CategoriaRepository(em).contar();

            if (clientes + produtos + pedidos + lojas + categorias > 0) {
                throw new IllegalStateException(
                        "A base ja contem registros. Execute a carga apenas em um banco vazio.");
            }
            return null;
        });
    }

    private void criarCadastros(Massa massa) {
        TransacaoJpa.executar(em -> {
            List<Loja> lojas = new ArrayList<>();
            for (LojaDado dado : massa.lojas()) {
                Loja loja = new Loja(dado.nome(),
                        new Endereco(dado.logradouro(), dado.cidade(), dado.uf()), dado.canal());
                em.persist(loja);
                lojas.add(loja);
            }

            List<Categoria> categorias = new ArrayList<>();
            for (var dado : massa.categorias()) {
                Categoria categoria = new Categoria(dado.nome(), dado.departamento());
                em.persist(categoria);
                categorias.add(categoria);
            }

            for (ProdutoDado dado : massa.produtos()) {
                em.persist(new Produto(dado.sku(), dado.nome(), dado.preco(),
                        categorias.get(dado.categoriaIndice())));
            }

            for (ClienteDado dado : massa.clientes()) {
                Cliente cliente = new Cliente(dado.nome(), dado.email(),
                        new Endereco(dado.logradouro(), dado.cidade(), dado.uf()), dado.cpf());
                cliente.definirPerfil(new PerfilCliente(dado.telefone(), dado.aceitaMarketing()));
                em.persist(cliente);
            }

            for (FuncionarioDado dado : massa.funcionarios()) {
                em.persist(new Funcionario(dado.nome(), dado.email(),
                        new Endereco(dado.logradouro(), dado.cidade(), dado.uf()),
                        dado.matricula(), lojas.get(dado.lojaIndice())));
            }
            return null;
        });
    }

    /** IDs em ordem crescente: a posicao na lista corresponde ao indice usado pelo gerador. */
    private Referencias carregarReferencias() {
        return TransacaoJpa.consultar(em -> new Referencias(
                em.createQuery("SELECT c.id FROM Cliente c ORDER BY c.id", Long.class).getResultList(),
                em.createQuery("SELECT l.id FROM Loja l ORDER BY l.id", Long.class).getResultList(),
                em.createQuery("SELECT p.id FROM Produto p ORDER BY p.id", Long.class).getResultList()
        ));
    }

    private void persistirLote(EntityManager em, Referencias referencias, List<PedidoDado> lote) {
        for (PedidoDado dado : lote) {
            Cliente cliente = em.getReference(Cliente.class, referencias.clientes().get(dado.clienteIndice()));
            Loja loja = em.getReference(Loja.class, referencias.lojas().get(dado.lojaIndice()));
            Pedido pedido = new Pedido(dado.dataHora(), dado.status(), cliente, loja);

            for (ItemDado item : dado.itens()) {
                Produto produto = em.getReference(Produto.class, referencias.produtos().get(item.produtoIndice()));
                pedido.adicionarItem(new ItemPedido(produto, item.quantidade(),
                        item.precoUnitario(), item.desconto()));
            }

            if (dado.pagamento() != null) {
                pedido.registrarPagamento(new Pagamento(dado.pagamento().forma(),
                        pedido.getValorTotal(), dado.pagamento().data()));
            }
            em.persist(pedido);
        }
    }

    private record Referencias(List<Long> clientes, List<Long> lojas, List<Long> produtos) {
    }
}
