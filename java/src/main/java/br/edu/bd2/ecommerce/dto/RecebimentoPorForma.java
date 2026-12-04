package br.edu.bd2.ecommerce.dto;

import br.edu.bd2.ecommerce.model.enums.FormaPagamento;
import java.math.BigDecimal;

public record RecebimentoPorForma(FormaPagamento formaPagamento, BigDecimal total) {
}
