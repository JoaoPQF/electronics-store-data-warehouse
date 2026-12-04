package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.model.Loja;
import jakarta.persistence.EntityManager;

public final class LojaRepository extends JpaGenericRepository<Loja> {

    public LojaRepository(EntityManager em) {
        super(em, Loja.class);
    }
}
