package br.edu.bd2.ecommerce.config;

import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityTransaction;

import java.util.function.Function;

/** Centraliza commit, rollback e fechamento do contexto JPA. */
public final class TransacaoJpa {

    private TransacaoJpa() {
    }

    public static <T> T executar(Function<EntityManager, T> trabalho) {
        EntityManager em = JpaUtil.criarEntityManager();
        EntityTransaction transacao = em.getTransaction();

        try {
            transacao.begin();
            T resultado = trabalho.apply(em);
            transacao.commit();
            return resultado;
        } catch (RuntimeException erro) {
            if (transacao.isActive()) {
                transacao.rollback();
            }
            throw erro;
        } finally {
            em.close();
        }
    }

    public static <T> T consultar(Function<EntityManager, T> trabalho) {
        EntityManager em = JpaUtil.criarEntityManager();
        try {
            return trabalho.apply(em);
        } finally {
            em.close();
        }
    }
}
