package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Embedded;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Inheritance;
import jakarta.persistence.InheritanceType;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

@Entity
@Table(name = "pessoa")
@Inheritance(strategy = InheritanceType.JOINED)
public abstract class Pessoa {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nome", nullable = false, length = 120)
    private String nome;

    @Column(name = "email", nullable = false, unique = true, length = 180)
    private String email;

    @Embedded
    private Endereco endereco;

    @Version
    private long versao;

    protected Pessoa() {
    }

    protected Pessoa(String nome, String email, Endereco endereco) {
        alterarDados(nome, email, endereco);
    }

    public void alterarDados(String nome, String email, Endereco endereco) {
        if (nome == null || nome.isBlank()) {
            throw new IllegalArgumentException("Nome e obrigatorio.");
        }
        if (email == null || !email.contains("@")) {
            throw new IllegalArgumentException("Email invalido.");
        }
        if (endereco == null) {
            throw new IllegalArgumentException("Endereco e obrigatorio.");
        }
        this.nome = nome.trim();
        this.email = email.trim().toLowerCase();
        this.endereco = endereco;
    }

    public Long getId() {
        return id;
    }

    public String getNome() {
        return nome;
    }

    public String getEmail() {
        return email;
    }

    public Endereco getEndereco() {
        return endereco;
    }

    public long getVersao() {
        return versao;
    }
}
