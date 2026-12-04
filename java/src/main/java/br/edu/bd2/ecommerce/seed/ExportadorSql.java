package br.edu.bd2.ecommerce.seed;

import br.edu.bd2.ecommerce.seed.GeradorDados.ClienteDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.FuncionarioDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.ItemDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.Massa;
import br.edu.bd2.ecommerce.seed.GeradorDados.PedidoDado;
import br.edu.bd2.ecommerce.seed.GeradorDados.ProdutoDado;

import java.io.IOException;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

/**
 * Exporta a massa do {@link GeradorDados} como comandos INSERT para o esquema que o Hibernate cria.
 * Os identificadores seguem a ordem de persistencia de {@link CargaDadosService} (IDENTITY), logo o
 * resultado e identico ao da carga pelo menu 1 da aplicacao.
 *
 * <p>Uso (nao precisa de Maven nem de banco):
 * {@code javac -d out -sourcepath src/main/java src/main/java/br/edu/bd2/ecommerce/seed/ExportadorSql.java}
 * e {@code java -cp out br.edu.bd2.ecommerce.seed.ExportadorSql dados.sql}</p>
 */
public final class ExportadorSql {

    private static final DateTimeFormatter TIMESTAMP = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final int LOTE = 500;

    private ExportadorSql() {
    }

    public static void main(String[] args) throws IOException {
        Path saida = Path.of(args.length > 0 ? args[0] : "oltp_dados.sql");
        Massa massa = GeradorDados.gerar();

        try (PrintWriter out = new PrintWriter(Files.newBufferedWriter(saida, StandardCharsets.UTF_8))) {
            // categoria
            List<String> linhas = new ArrayList<>();
            for (int i = 0; i < massa.categorias().size(); i++) {
                var c = massa.categorias().get(i);
                linhas.add("(%d, %s, %s)".formatted(i + 1, txt(c.departamento()), txt(c.nome())));
            }
            escrever(out, "categoria", "id, departamento, nome", linhas);

            // loja
            linhas = new ArrayList<>();
            for (int i = 0; i < massa.lojas().size(); i++) {
                var l = massa.lojas().get(i);
                linhas.add("(%d, %s, %s, %s, %s, %s)".formatted(i + 1, txt(l.canal().name()), txt(l.cidade()),
                        txt(l.logradouro()), txt(l.uf()), txt(l.nome())));
            }
            escrever(out, "loja", "id, canal, cidade, logradouro, uf, nome", linhas);

            // produto
            linhas = new ArrayList<>();
            for (int i = 0; i < massa.produtos().size(); i++) {
                ProdutoDado p = massa.produtos().get(i);
                linhas.add("(%d, true, %s, %s, %s, 0, %d)".formatted(i + 1, txt(p.nome().trim()),
                        p.preco().toPlainString(), txt(p.sku().trim().toUpperCase()), p.categoriaIndice() + 1));
            }
            escrever(out, "produto", "id, ativo, nome, preco, sku, versao, categoria_id", linhas);

            // pessoa: clientes (1..N) e depois funcionarios, como em CargaDadosService
            linhas = new ArrayList<>();
            int idPessoa = 0;
            for (ClienteDado c : massa.clientes()) {
                idPessoa++;
                linhas.add("(%d, %s, %s, %s, %s, %s, 0)".formatted(idPessoa, txt(c.email().trim().toLowerCase()),
                        txt(c.cidade()), txt(c.logradouro()), txt(c.uf()), txt(c.nome().trim())));
            }
            for (FuncionarioDado f : massa.funcionarios()) {
                idPessoa++;
                linhas.add("(%d, %s, %s, %s, %s, %s, 0)".formatted(idPessoa, txt(f.email().trim().toLowerCase()),
                        txt(f.cidade()), txt(f.logradouro()), txt(f.uf()), txt(f.nome().trim())));
            }
            escrever(out, "pessoa", "id, email, cidade, logradouro, uf, nome, versao", linhas);

            // cliente e perfil_cliente
            linhas = new ArrayList<>();
            List<String> perfis = new ArrayList<>();
            for (int i = 0; i < massa.clientes().size(); i++) {
                ClienteDado c = massa.clientes().get(i);
                linhas.add("(%s, %d)".formatted(txt(c.cpf()), i + 1));
                perfis.add("(%d, %s, %s)".formatted(i + 1, c.aceitaMarketing(), txt(c.telefone())));
            }
            escrever(out, "cliente", "cpf, id", linhas);
            escrever(out, "perfil_cliente", "cliente_id, aceita_marketing, telefone", perfis);

            // funcionario
            linhas = new ArrayList<>();
            for (int i = 0; i < massa.funcionarios().size(); i++) {
                FuncionarioDado f = massa.funcionarios().get(i);
                linhas.add("(%s, %d, %d)".formatted(txt(f.matricula()), massa.clientes().size() + i + 1,
                        f.lojaIndice() + 1));
            }
            escrever(out, "funcionario", "matricula, id, loja_id", linhas);

            // pagamento, pedido e item_pedido (ids na ordem dos pedidos)
            List<String> pagamentos = new ArrayList<>();
            List<String> pedidos = new ArrayList<>();
            List<String> itens = new ArrayList<>();
            int idPagamento = 0;
            int idItem = 0;
            for (int p = 0; p < massa.pedidos().size(); p++) {
                PedidoDado pedido = massa.pedidos().get(p);
                String referenciaPagamento = "NULL";
                if (pedido.pagamento() != null) {
                    idPagamento++;
                    referenciaPagamento = String.valueOf(idPagamento);
                    pagamentos.add("(%d, %s, %s, %s)".formatted(idPagamento, ts(pedido.pagamento().data()),
                            txt(pedido.pagamento().forma().name()), pedido.pagamento().valor().toPlainString()));
                }
                pedidos.add("(%d, %s, %s, %d, %d, %s)".formatted(p + 1, ts(pedido.dataHora()),
                        txt(pedido.status().name()), pedido.clienteIndice() + 1, pedido.lojaIndice() + 1,
                        referenciaPagamento));
                for (ItemDado item : pedido.itens()) {
                    idItem++;
                    var bruto = item.precoUnitario().multiply(java.math.BigDecimal.valueOf(item.quantidade()));
                    itens.add("(%d, %s, %s, %d, %s, %s, %d, %d)".formatted(idItem,
                            item.desconto().toPlainString(), item.precoUnitario().toPlainString(),
                            item.quantidade(), bruto.toPlainString(), bruto.subtract(item.desconto()).toPlainString(),
                            p + 1, item.produtoIndice() + 1));
                }
            }
            escrever(out, "pagamento", "id, data_pagamento, forma_pagamento, valor", pagamentos);
            escrever(out, "pedido", "id, data_hora, status, cliente_id, loja_id, pagamento_id", pedidos);
            escrever(out, "item_pedido",
                    "id, desconto, preco_unitario, quantidade, valor_bruto, valor_liquido, pedido_id, produto_id", itens);

            // metadados para atualizar as sequencias (lidos pelo script que monta o dump completo)
            System.out.println("categoria=" + massa.categorias().size());
            System.out.println("loja=" + massa.lojas().size());
            System.out.println("produto=" + massa.produtos().size());
            System.out.println("pessoa=" + idPessoa);
            System.out.println("pagamento=" + idPagamento);
            System.out.println("pedido=" + massa.pedidos().size());
            System.out.println("item_pedido=" + idItem);
        }
    }

    private static void escrever(PrintWriter out, String tabela, String colunas, List<String> linhas) {
        out.println("-- Dados: " + tabela + " (" + linhas.size() + " linhas)");
        for (int i = 0; i < linhas.size(); i += LOTE) {
            List<String> parte = linhas.subList(i, Math.min(i + LOTE, linhas.size()));
            out.println("INSERT INTO public." + tabela + " (" + colunas + ") VALUES");
            out.println("\t" + String.join(",\n\t", parte) + ";");
        }
        out.println();
    }

    private static String txt(String valor) {
        return "'" + valor.replace("'", "''") + "'";
    }

    private static String ts(LocalDateTime data) {
        return "'" + TIMESTAMP.format(data) + "'";
    }
}
