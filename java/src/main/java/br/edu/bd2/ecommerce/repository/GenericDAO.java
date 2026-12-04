package br.edu.bd2.ecommerce.repository;

import java.util.List;
import java.util.Optional;

/** Contrato generico de CRUD exigido na disciplina. */
public interface GenericDAO<T, ID> {

    void salvar(T entidade);

    T atualizar(T entidade);

    Optional<T> buscarPorId(ID id);

    List<T> listar(int pagina, int tamanho);

    long contar();

    void excluir(T entidade);
}
