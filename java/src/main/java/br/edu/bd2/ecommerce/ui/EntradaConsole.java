package br.edu.bd2.ecommerce.ui;

import java.math.BigDecimal;
import java.util.Scanner;

/** Leitura centralizada da entrada de terminal. */
public final class EntradaConsole {

    private final Scanner scanner = new Scanner(System.in);

    public String texto(String rotulo) {
        System.out.print(rotulo + ": ");
        return scanner.nextLine().trim();
    }

    public int inteiro(String rotulo) {
        return Integer.parseInt(texto(rotulo));
    }

    public Long id(String rotulo) {
        return Long.parseLong(texto(rotulo));
    }

    public BigDecimal decimal(String rotulo) {
        return new BigDecimal(texto(rotulo).replace(',', '.'));
    }
}
