package br.edu.bd2.ecommerce.dto;

import java.math.BigDecimal;

public record TotalCliente(Long clienteId, String cliente, BigDecimal total) {
}
