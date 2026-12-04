package br.edu.bd2.ecommerce.service;

import br.edu.bd2.ecommerce.config.TransacaoJpa;
import br.edu.bd2.ecommerce.dto.CategoriaResumo;
import br.edu.bd2.ecommerce.dto.ProdutoResumo;
import br.edu.bd2.ecommerce.model.Categoria;
import br.edu.bd2.ecommerce.model.Produto;
import br.edu.bd2.ecommerce.repository.CategoriaRepository;
import br.edu.bd2.ecommerce.repository.ProdutoRepository;

import java.math.BigDecimal;
import java.util.List;
import java.util.NoSuchElementException;

/** Regras de negocio do catalogo de produtos. */
public final class ProdutoService {

    public Long cadastrar(String sku, String nome, BigDecimal preco, Long categoriaId) {
        return TransacaoJpa.executar(em -> {
            ProdutoRepository produtos = new ProdutoRepository(em);
            Categoria categoria = new CategoriaRepository(em).buscarPorId(categoriaId)
                    .orElseThrow(() -> new NoSuchElementException("Categoria inexistente: " + categoriaId));

            if (produtos.buscarPorSku(sku).isPresent()) {
                throw new IllegalArgumentException("SKU ja cadastrado.");
            }

            Produto produto = new Produto(sku, nome, preco, categoria);
            produtos.salvar(produto);
            em.flush();
            return produto.getId();
        });
    }

    public List<ProdutoResumo> listar(int pagina, int tamanho) {
        return TransacaoJpa.consultar(em -> new ProdutoRepository(em).listar(pagina, tamanho)
                .stream()
                .map(ProdutoService::resumir)
                .toList());
    }

    public ProdutoResumo buscar(Long id) {
        return TransacaoJpa.consultar(em -> resumir(new ProdutoRepository(em)
                .buscarPorId(id)
                .orElseThrow(() -> new NoSuchElementException("Produto nao encontrado: " + id))));
    }

    public List<CategoriaResumo> listarCategorias() {
        return TransacaoJpa.consultar(em -> new CategoriaRepository(em).listar(0, 100)
                .stream()
                .map(c -> new CategoriaResumo(c.getId(), c.getNome(), c.getDepartamento()))
                .toList());
    }

    public void atualizar(Long id, String nome, BigDecimal preco) {
        TransacaoJpa.executar(em -> {
            Produto produto = new ProdutoRepository(em).buscarPorId(id)
                    .orElseThrow(() -> new NoSuchElementException("Produto nao encontrado: " + id));
            produto.alterarDados(nome, preco);
            return null;
        });
    }

    public void excluir(Long id) {
        TransacaoJpa.executar(em -> {
            ProdutoRepository repositorio = new ProdutoRepository(em);
            Produto produto = repositorio.buscarPorId(id)
                    .orElseThrow(() -> new NoSuchElementException("Produto nao encontrado: " + id));
            if (repositorio.contarItensEmPedidos(id) > 0) {
                throw new IllegalStateException(
                        "Produto possui historico de vendas e nao pode ser excluido. " +
                                "Utilize a desativacao logica.");
            }
            repositorio.excluir(produto);
            return null;
        });
    }

    public void desativar(Long id) {
        TransacaoJpa.executar(em -> {
            Produto produto = new ProdutoRepository(em).buscarPorId(id)
                    .orElseThrow(() -> new NoSuchElementException("Produto nao encontrado: " + id));
            produto.desativar();
            return null;
        });
    }

    private static ProdutoResumo resumir(Produto produto) {
        return new ProdutoResumo(produto.getId(), produto.getSku(), produto.getNome(),
                produto.getPreco(), produto.getCategoria().getNome(), produto.isAtivo());
    }
}
