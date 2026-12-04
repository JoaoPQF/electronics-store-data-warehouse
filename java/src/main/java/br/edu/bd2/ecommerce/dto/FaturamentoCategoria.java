package br.edu.bd2.ecommerce.dto;

import java.math.BigDecimal;

public record FaturamentoCategoria(Long categoriaId, String categoria, BigDecimal total) {
}
