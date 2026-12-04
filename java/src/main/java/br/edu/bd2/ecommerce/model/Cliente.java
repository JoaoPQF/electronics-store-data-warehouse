package br.edu.bd2.ecommerce.model;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Entity
@Table(name = "cliente")
public class Cliente extends Pessoa {

    @Column(name = "cpf", nullable = false, unique = true, length = 11)
    private String cpf;

    @OneToOne(mappedBy = "cliente", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    private PerfilCliente perfil;

    @OneToMany(mappedBy = "cliente", fetch = FetchType.LAZY)
    private List<Pedido> pedidos = new ArrayList<>();

    protected Cliente() {
    }

    public Cliente(String nome, String email, Endereco endereco, String cpf) {
        super(nome, email, endereco);
        if (cpf == null || !cpf.matches("\\d{11}")) {
            throw new IllegalArgumentException("O CPF cadastrado deve conter 11 digitos.");
        }
        this.cpf = cpf;
    }

    public void definirPerfil(PerfilCliente novoPerfil) {
        if (this.perfil != null) {
            this.perfil.associarCliente(null);
        }
        this.perfil = novoPerfil;
        if (novoPerfil != null) {
            novoPerfil.associarCliente(this);
        }
    }

    public String getCpf() {
        return cpf;
    }

    public PerfilCliente getPerfil() {
        return perfil;
    }

    public List<Pedido> getPedidos() {
        return Collections.unmodifiableList(pedidos);
    }
}
