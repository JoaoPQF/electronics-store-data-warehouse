package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

import java.math.BigDecimal;

@Entity
@Table(name = "item_pedido")
public class ItemPedido {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "pedido_id", nullable = false)
    private Pedido pedido;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "produto_id", nullable = false)
    private Produto produto;

    @Column(name = "quantidade", nullable = false)
    private int quantidade;

    @Column(name = "preco_unitario", nullable = false, precision = 14, scale = 2)
    private BigDecimal precoUnitario;

    @Column(name = "desconto", nullable = false, precision = 14, scale = 2)
    private BigDecimal desconto;

    @Column(name = "valor_bruto", nullable = false, precision = 14, scale = 2)
    private BigDecimal valorBruto;

    @Column(name = "valor_liquido", nullable = false, precision = 14, scale = 2)
    private BigDecimal valorLiquido;

    protected ItemPedido() {
    }

    public ItemPedido(Produto produto, int quantidade, BigDecimal precoUnitario, BigDecimal desconto) {
        if (produto == null || quantidade <= 0 || precoUnitario == null || precoUnitario.signum() <= 0) {
            throw new IllegalArgumentException("Produto, quantidade e preco devem ser validos.");
        }
        if (desconto == null || desconto.signum() < 0) {
            throw new IllegalArgumentException("Desconto nao pode ser negativo.");
        }
        this.valorBruto = precoUnitario.multiply(BigDecimal.valueOf(quantidade));
        if (desconto.compareTo(valorBruto) >= 0) {
            throw new IllegalArgumentException("Desconto deve ser inferior ao valor bruto.");
        }
        this.produto = produto;
        this.quantidade = quantidade;
        this.precoUnitario = precoUnitario;
        this.desconto = desconto;
        this.valorLiquido = valorBruto.subtract(desconto);
    }

    void associarPedido(Pedido pedido) {
        this.pedido = pedido;
    }

    public Long getId() {
        return id;
    }

    public Produto getProduto() {
        return produto;
    }

    public int getQuantidade() {
        return quantidade;
    }

    public BigDecimal getPrecoUnitario() {
        return precoUnitario;
    }

    public BigDecimal getDesconto() {
        return desconto;
    }

    public BigDecimal getValorBruto() {
        return valorBruto;
    }

    public BigDecimal getValorLiquido() {
        return valorLiquido;
    }
}
