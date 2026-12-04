package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Entity
@Table(name = "categoria")
public class Categoria {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nome", nullable = false, unique = true, length = 100)
    private String nome;

    @Column(name = "departamento", nullable = false, length = 100)
    private String departamento;

    @OneToMany(mappedBy = "categoria", fetch = FetchType.LAZY)
    private List<Produto> produtos = new ArrayList<>();

    protected Categoria() {
    }

    public Categoria(String nome, String departamento) {
        if (nome == null || nome.isBlank() || departamento == null || departamento.isBlank()) {
            throw new IllegalArgumentException("Nome e departamento sao obrigatorios.");
        }
        this.nome = nome.trim();
        this.departamento = departamento.trim();
    }

    public Long getId() {
        return id;
    }

    public String getNome() {
        return nome;
    }

    public String getDepartamento() {
        return departamento;
    }

    public List<Produto> getProdutos() {
        return Collections.unmodifiableList(produtos);
    }
}
