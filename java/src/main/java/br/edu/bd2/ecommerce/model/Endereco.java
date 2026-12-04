package br.edu.bd2.ecommerce.model;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;

@Embeddable
public class Endereco {

    @Column(name = "logradouro", length = 150, nullable = false)
    private String logradouro;

    @Column(name = "cidade", length = 100, nullable = false)
    private String cidade;

    @Column(name = "uf", length = 2, nullable = false)
    private String uf;

    protected Endereco() {
    }

    public Endereco(String logradouro, String cidade, String uf) {
        this.logradouro = exigir(logradouro, "Logradouro");
        this.cidade = exigir(cidade, "Cidade");
        String ufNormalizada = exigir(uf, "UF").toUpperCase();
        if (ufNormalizada.length() != 2) {
            throw new IllegalArgumentException("UF deve conter exatamente 2 letras.");
        }
        this.uf = ufNormalizada;
    }

    private static String exigir(String texto, String campo) {
        if (texto == null || texto.isBlank()) {
            throw new IllegalArgumentException(campo + " nao pode estar vazio.");
        }
        return texto.trim();
    }

    public String getLogradouro() {
        return logradouro;
    }

    public String getCidade() {
        return cidade;
    }

    public String getUf() {
        return uf;
    }
}
