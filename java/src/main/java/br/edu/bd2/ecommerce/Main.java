package br.edu.bd2.ecommerce;

import br.edu.bd2.ecommerce.config.JpaUtil;
import br.edu.bd2.ecommerce.ui.ConsoleApp;

public final class Main {

    private Main() {
    }

    public static void main(String[] args) {
        try {
            new ConsoleApp().executar();
        } finally {
            JpaUtil.fechar();
        }
    }
}
