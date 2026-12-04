package br.edu.bd2.ecommerce.model;

import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.NamedQuery;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Entity
@Table(name = "pedido")
@NamedQuery(
        name = "Pedido.porPeriodo",
        query = "SELECT p FROM Pedido p JOIN FETCH p.cliente " +
                "WHERE p.dataHora BETWEEN :inicio AND :fim ORDER BY p.dataHora"
)
public class Pedido {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "data_hora", nullable = false)
    private LocalDateTime dataHora;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 20)
    private StatusPedido status;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "cliente_id", nullable = false)
    private Cliente cliente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "loja_id", nullable = false)
    private Loja loja;

    @OneToMany(mappedBy = "pedido", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<ItemPedido> itens = new ArrayList<>();

    @OneToOne(fetch = FetchType.LAZY, cascade = CascadeType.ALL, orphanRemoval = true)
    @JoinColumn(name = "pagamento_id", unique = true)
    private Pagamento pagamento;

    protected Pedido() {
    }

    public Pedido(LocalDateTime dataHora, StatusPedido status, Cliente cliente, Loja loja) {
        if (dataHora == null || status == null || cliente == null || loja == null) {
            throw new IllegalArgumentException("Pedido exige data, status, cliente e loja.");
        }
        this.dataHora = dataHora;
        this.status = status;
        this.cliente = cliente;
        this.loja = loja;
    }

    public void adicionarItem(ItemPedido item) {
        if (item == null) {
            throw new IllegalArgumentException("Item nao pode ser nulo.");
        }
        itens.add(item);
        item.associarPedido(this);
    }

    public void registrarPagamento(Pagamento pagamento) {
        if (this.status == StatusPedido.CANCELADO) {
            throw new IllegalStateException("Pedido cancelado nao pode receber pagamento.");
        }
        if (pagamento == null || itens.isEmpty()) {
            throw new IllegalArgumentException("Pagamento exige itens e valor valido.");
        }
        if (pagamento.getValor().compareTo(getValorTotal()) != 0) {
            throw new IllegalArgumentException("Pagamento difere do total do pedido.");
        }
        this.pagamento = pagamento;
        if (status == StatusPedido.CRIADO) {
            status = StatusPedido.PAGO;
        }
    }

    public BigDecimal getValorTotal() {
        return itens.stream()
                .map(ItemPedido::getValorLiquido)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    public Long getId() {
        return id;
    }

    public LocalDateTime getDataHora() {
        return dataHora;
    }

    public StatusPedido getStatus() {
        return status;
    }

    public Cliente getCliente() {
        return cliente;
    }

    public Loja getLoja() {
        return loja;
    }

    public List<ItemPedido> getItens() {
        return Collections.unmodifiableList(itens);
    }

    public Pagamento getPagamento() {
        return pagamento;
    }
}
