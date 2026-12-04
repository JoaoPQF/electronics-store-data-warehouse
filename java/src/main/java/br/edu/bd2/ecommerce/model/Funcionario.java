package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "funcionario")
public class Funcionario extends Pessoa {

    @Column(name = "matricula", nullable = false, unique = true, length = 30)
    private String matricula;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "loja_id", nullable = false)
    private Loja loja;

    protected Funcionario() {
    }

    public Funcionario(String nome, String email, Endereco endereco, String matricula, Loja loja) {
        super(nome, email, endereco);
        if (matricula == null || matricula.isBlank() || loja == null) {
            throw new IllegalArgumentException("Matricula e loja sao obrigatorias.");
        }
        this.matricula = matricula.trim();
        this.loja = loja;
    }

    public String getMatricula() {
        return matricula;
    }

    public Loja getLoja() {
        return loja;
    }
}
