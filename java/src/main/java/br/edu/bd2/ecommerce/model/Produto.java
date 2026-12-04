package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.NamedQuery;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.math.BigDecimal;

@Entity
@Table(name = "produto")
@NamedQuery(
        name = "Produto.ativosPorCategoria",
        query = "SELECT p FROM Produto p " +
                "WHERE p.categoria.id = :categoriaId AND p.ativo = true ORDER BY p.nome"
)
public class Produto {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "sku", nullable = false, unique = true, length = 30)
    private String sku;

    @Column(name = "nome", nullable = false, length = 150)
    private String nome;

    @Column(name = "preco", nullable = false, precision = 14, scale = 2)
    private BigDecimal preco;

    @Column(name = "ativo", nullable = false)
    private boolean ativo = true;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "categoria_id", nullable = false)
    private Categoria categoria;

    @Version
    private long versao;

    protected Produto() {
    }

    public Produto(String sku, String nome, BigDecimal preco, Categoria categoria) {
        if (sku == null || sku.isBlank() || categoria == null) {
            throw new IllegalArgumentException("SKU e categoria sao obrigatorios.");
        }
        this.sku = sku.trim().toUpperCase();
        this.categoria = categoria;
        alterarDados(nome, preco);
    }

    public void alterarDados(String nome, BigDecimal preco) {
        if (nome == null || nome.isBlank() || preco == null || preco.signum() <= 0) {
            throw new IllegalArgumentException("Nome e preco positivo sao obrigatorios.");
        }
        if (preco.scale() > 2) {
            throw new IllegalArgumentException("Preco deve ter no maximo duas casas decimais.");
        }
        this.nome = nome.trim();
        this.preco = preco;
    }

    public void desativar() {
        this.ativo = false;
    }

    public Long getId() {
        return id;
    }

    public String getSku() {
        return sku;
    }

    public String getNome() {
        return nome;
    }

    public BigDecimal getPreco() {
        return preco;
    }

    public Categoria getCategoria() {
        return categoria;
    }

    public boolean isAtivo() {
        return ativo;
    }
}
