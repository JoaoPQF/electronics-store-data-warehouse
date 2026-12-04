package br.edu.bd2.ecommerce.config;

import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityManagerFactory;
import jakarta.persistence.Persistence;

import java.util.HashMap;
import java.util.Map;


public final class JpaUtil {

    private static EntityManagerFactory factory;

    private JpaUtil() {
    }

  
    private static final String URL_PADRAO = "jdbc:postgresql://localhost:5432/ecommerce_bd2";

    private static EntityManagerFactory criarFactory() {
      
        Map<String, Object> configuracoes = new HashMap<>();
        configuracoes.put("jakarta.persistence.jdbc.url", ambiente("DB_URL", URL_PADRAO));
        configuracoes.put("jakarta.persistence.jdbc.user", ambiente("DB_USER", "postgres"));
        configuracoes.put("jakarta.persistence.jdbc.password", obrigatoria("DB_PASSWORD"));
        configuracoes.put("jakarta.persistence.jdbc.driver", "org.postgresql.Driver");

        return Persistence.createEntityManagerFactory("ecommercePU", configuracoes);
    }

    private static String obrigatoria(String nome) {
        String valor = System.getenv(nome);
        if (valor == null || valor.isBlank()) {
            throw new IllegalStateException("Defina a variavel de ambiente " + nome + ". Veja o README.md.");
        }
        return valor;
    }

    private static String ambiente(String nome, String padrao) {
        String valor = System.getenv(nome);
        return valor == null || valor.isBlank() ? padrao : valor;
    }

    public static synchronized EntityManager criarEntityManager() {
        if (factory == null) {
            factory = criarFactory();
        }
        return factory.createEntityManager();
    }

    public static synchronized void fechar() {
        if (factory != null && factory.isOpen()) {
            factory.close();
            factory = null;
        }
    }
}
