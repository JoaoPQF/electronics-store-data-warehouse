package br.edu.bd2.ecommerce.model;

import br.edu.bd2.ecommerce.model.enums.CanalVenda;
import jakarta.persistence.Column;
import jakarta.persistence.Embedded;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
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
@Table(name = "loja")
public class Loja {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "nome", nullable = false, length = 100)
    private String nome;

    @Embedded
    private Endereco endereco;

    @Enumerated(EnumType.STRING)
    @Column(name = "canal", nullable = false, length = 20)
    private CanalVenda canal;

    @OneToMany(mappedBy = "loja", fetch = FetchType.LAZY)
    private List<Pedido> pedidos = new ArrayList<>();

    protected Loja() {
    }

    public Loja(String nome, Endereco endereco, CanalVenda canal) {
        if (nome == null || nome.isBlank() || endereco == null || canal == null) {
            throw new IllegalArgumentException("Loja exige nome, endereco e canal.");
        }
        this.nome = nome.trim();
        this.endereco = endereco;
        this.canal = canal;
    }

    public Long getId() {
        return id;
    }

    public String getNome() {
        return nome;
    }

    public Endereco getEndereco() {
        return endereco;
    }

    public CanalVenda getCanal() {
        return canal;
    }

    public List<Pedido> getPedidos() {
        return Collections.unmodifiableList(pedidos);
    }
}
