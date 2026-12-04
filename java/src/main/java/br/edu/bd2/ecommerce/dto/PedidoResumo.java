package br.edu.bd2.ecommerce.dto;

import br.edu.bd2.ecommerce.model.enums.StatusPedido;
import java.math.BigDecimal;
import java.time.LocalDateTime;

public record PedidoResumo(Long id, LocalDateTime dataHora, StatusPedido status,
                           String cliente, String loja, BigDecimal total) {
}
