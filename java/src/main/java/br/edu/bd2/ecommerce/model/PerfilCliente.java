package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.MapsId;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "perfil_cliente")
public class PerfilCliente {

    @Id
    private Long id;

    @MapsId
    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "cliente_id", nullable = false)
    private Cliente cliente;

    @Column(name = "telefone", nullable = false, length = 20)
    private String telefone;

    @Column(name = "aceita_marketing", nullable = false)
    private boolean aceitaMarketing;

    protected PerfilCliente() {
    }

    public PerfilCliente(String telefone, boolean aceitaMarketing) {
        alterarPreferencias(telefone, aceitaMarketing);
    }

    void associarCliente(Cliente cliente) {
        this.cliente = cliente;
    }

    public void alterarPreferencias(String telefone, boolean aceitaMarketing) {
        if (telefone == null || telefone.isBlank()) {
            throw new IllegalArgumentException("Telefone obrigatorio.");
        }
        this.telefone = telefone.trim();
        this.aceitaMarketing = aceitaMarketing;
    }

    public Long getId() {
        return id;
    }

    public String getTelefone() {
        return telefone;
    }

    public boolean isAceitaMarketing() {
        return aceitaMarketing;
    }
}
