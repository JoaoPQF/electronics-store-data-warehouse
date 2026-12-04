package br.edu.bd2.ecommerce.repository;

import jakarta.persistence.EntityManager;

import java.util.List;
import java.util.Optional;

/**
 * Implementacao reutilizavel; a transacao e controlada pela camada de servico.
 * Um EntityManager e compartilhado pelos repositories durante a mesma operacao.
 */
public abstract class JpaGenericRepository<T> implements GenericDAO<T, Long> {

    protected final EntityManager em;
    private final Class<T> tipo;
    private final String entidadeJpql;

    protected JpaGenericRepository(EntityManager em, Class<T> tipo) {
        this.em = em;
        this.tipo = tipo;
        this.entidadeJpql = em.getMetamodel().entity(tipo).getName();
    }

    @Override
    public void salvar(T entidade) {
        em.persist(entidade);
    }

    @Override
    public T atualizar(T entidade) {
        return em.merge(entidade);
    }

    @Override
    public Optional<T> buscarPorId(Long id) {
        return Optional.ofNullable(em.find(tipo, id));
    }

    @Override
    public List<T> listar(int pagina, int tamanho) {
        validarPaginacao(pagina, tamanho);
        return em.createQuery("SELECT e FROM " + entidadeJpql + " e ORDER BY e.id", tipo)
                .setFirstResult(pagina * tamanho)
                .setMaxResults(tamanho)
                .getResultList();
    }

    @Override
    public long contar() {
        return em.createQuery("SELECT COUNT(e) FROM " + entidadeJpql + " e", Long.class)
                .getSingleResult();
    }

    @Override
    public void excluir(T entidade) {
        em.remove(em.contains(entidade) ? entidade : em.merge(entidade));
    }

    protected static void validarPaginacao(int pagina, int tamanho) {
        if (pagina < 0 || tamanho < 1 || tamanho > 1000) {
            throw new IllegalArgumentException("Pagina >= 0 e tamanho entre 1 e 1000.");
        }
    }
}
