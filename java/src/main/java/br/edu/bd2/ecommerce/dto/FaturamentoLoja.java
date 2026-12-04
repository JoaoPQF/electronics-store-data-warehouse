package br.edu.bd2.ecommerce.dto;

import java.math.BigDecimal;

public record FaturamentoLoja(Long lojaId, String loja, BigDecimal total) {
}
