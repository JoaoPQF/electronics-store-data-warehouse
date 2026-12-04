package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.model.Categoria;
import jakarta.persistence.EntityManager;

public final class CategoriaRepository extends JpaGenericRepository<Categoria> {

    public CategoriaRepository(EntityManager em) {
        super(em, Categoria.class);
    }
}
