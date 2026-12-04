package br.edu.bd2.ecommerce.repository;

import br.edu.bd2.ecommerce.model.Cliente;
import jakarta.persistence.EntityManager;

import java.util.Optional;

public final class ClienteRepository extends JpaGenericRepository<Cliente> {

    public ClienteRepository(EntityManager em) {
        super(em, Cliente.class);
    }

    public Optional<Cliente> buscarPorEmail(String email) {
        return em.createQuery("SELECT c FROM Cliente c WHERE c.email = :email", Cliente.class)
                .setParameter("email", email.trim().toLowerCase())
                .getResultStream()
                .findFirst();
    }

    public boolean cpfJaCadastrado(String cpf) {
        Long quantidade = em.createQuery(
                        "SELECT COUNT(c) FROM Cliente c WHERE c.cpf = :cpf", Long.class)
                .setParameter("cpf", cpf)
                .getSingleResult();
        return quantidade > 0;
    }

    public long contarPedidos(Long clienteId) {
        return em.createQuery(
                        "SELECT COUNT(p) FROM Pedido p WHERE p.cliente.id = :clienteId", Long.class)
                .setParameter("clienteId", clienteId)
                .getSingleResult();
    }
}
