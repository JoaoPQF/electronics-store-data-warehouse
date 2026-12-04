package br.edu.bd2.ecommerce.dto;

import java.math.BigDecimal;

public record ProdutoResumo(Long id, String sku, String nome, BigDecimal preco,
                            String categoria, boolean ativo) {
}
