package br.edu.bd2.ecommerce.seed;

import br.edu.bd2.ecommerce.model.enums.CanalVenda;
import br.edu.bd2.ecommerce.model.enums.FormaPagamento;
import br.edu.bd2.ecommerce.model.enums.StatusPedido;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

/**
 * Gerador deterministico da massa de dados (Java puro, sem JPA).
 *
 * <p>Separar a geracao da persistencia permite: (1) a carga JPA ({@link CargaDadosService})
 * e o exportador SQL ({@link ExportadorSql}) produzirem exatamente os mesmos dados;
 * (2) testar o gerador sem banco.</p>
 *
 * <p>Realismo adotado: nomes e enderecos brasileiros, CPFs sinteticos com digito verificador
 * valido, marcas ficticias, precos terminados em ,90, sazonalidade (Dia das Maes, Black Friday,
 * Natal), crescimento anual, tres perfis de cliente (frequente, regular, ocasional) com
 * preferencias de categoria distintas, descontos (PIX e Black Friday) e status coerentes com a
 * idade do pedido.</p>
 */
public final class GeradorDados {

    public static final int CLIENTES = 220;
    public static final int PRODUTOS = 100;
    public static final int LOJAS = 5;
    public static final int PEDIDOS = 2_300;
    public static final long SEMENTE = 20_261_115L;

    /** Primeiro dia com vendas (inclusivo). */
    public static final LocalDate DATA_INICIAL = LocalDate.of(2024, 1, 1);
    /** Fim do periodo (exclusivo): vendas de 01/01/2024 a 31/10/2026. */
    public static final LocalDate DATA_LIMITE = LocalDate.of(2026, 11, 1);

    // ----------------------------------------------------------------- registros de saida

    public record LojaDado(String nome, String logradouro, String cidade, String uf, CanalVenda canal) {
    }

    public record CategoriaDado(String nome, String departamento) {
    }

    public record ProdutoDado(String sku, String nome, BigDecimal preco, int categoriaIndice) {
    }

    public record ClienteDado(String nome, String email, String cpf, String logradouro, String cidade,
                              String uf, String telefone, boolean aceitaMarketing, int segmento) {
    }

    public record FuncionarioDado(String nome, String email, String matricula, String logradouro,
                                  String cidade, String uf, int lojaIndice) {
    }

    public record ItemDado(int produtoIndice, int quantidade, BigDecimal precoUnitario, BigDecimal desconto) {
    }

    public record PagamentoDado(FormaPagamento forma, BigDecimal valor, LocalDateTime data) {
    }

    /** {@code pagamento} e nulo para pedidos CRIADO e CANCELADO. */
    public record PedidoDado(LocalDateTime dataHora, StatusPedido status, int clienteIndice, int lojaIndice,
                             List<ItemDado> itens, PagamentoDado pagamento) {
    }

    public record Massa(List<LojaDado> lojas, List<CategoriaDado> categorias, List<ProdutoDado> produtos,
                        List<ClienteDado> clientes, List<FuncionarioDado> funcionarios,
                        List<PedidoDado> pedidos) {
    }

    // ----------------------------------------------------------------- tabelas de apoio

    private record Tipo(String prefixo, int minimo, int maximo, String[] variantes) {
    }

    private record CategoriaSpec(String nome, String departamento, String sigla, Tipo[] tipos) {
    }

    private static final String[] MARCAS = {
            "Zenith", "Nordik", "Aurora", "Vortex", "Lumina", "Orbit", "Titan", "Kairos", "Solaris", "Pixelon"
    };

    private static final CategoriaSpec[] CATEGORIAS = {
            new CategoriaSpec("Celulares", "Telefonia", "CEL", new Tipo[]{
                    new Tipo("Smartphone", 900, 6500, new String[]{"64GB", "128GB", "256GB", "512GB"})}),
            new CategoriaSpec("Notebooks", "Computacao", "NOT", new Tipo[]{
                    new Tipo("Notebook", 2500, 12000, new String[]{"i5 8GB 256GB SSD", "i5 16GB 512GB SSD",
                            "i7 16GB 512GB SSD", "i7 32GB 1TB SSD", "Ryzen 5 8GB 256GB SSD"})}),
            new CategoriaSpec("Monitores", "Computacao", "MON", new Tipo[]{
                    new Tipo("Monitor", 700, 4000, new String[]{"21.5pol Full HD", "24pol Full HD",
                            "27pol QHD", "27pol 4K", "32pol 4K"})}),
            new CategoriaSpec("Perifericos", "Acessorios", "PER", new Tipo[]{
                    new Tipo("Teclado Mecanico", 150, 900, new String[]{"ABNT2", "ABNT2 RGB"}),
                    new Tipo("Mouse Gamer", 60, 500, new String[]{"6400dpi", "12000dpi"}),
                    new Tipo("Webcam", 120, 800, new String[]{"Full HD", "4K"}),
                    new Tipo("Headset Gamer", 150, 1000, new String[]{"7.1", "Estereo"})}),
            new CategoriaSpec("Televisores", "Audio e Video", "TV", new Tipo[]{
                    new Tipo("Smart TV", 1500, 9000, new String[]{"43pol Full HD", "50pol 4K", "55pol 4K",
                            "65pol 4K", "75pol QLED 4K"})}),
            new CategoriaSpec("Tablets", "Telefonia", "TAB", new Tipo[]{
                    new Tipo("Tablet", 800, 5000, new String[]{"64GB", "128GB", "256GB"})}),
            new CategoriaSpec("Consoles", "Games", "CON", new Tipo[]{
                    new Tipo("Console", 2500, 5500, new String[]{"512GB", "1TB", "Digital 825GB"}),
                    new Tipo("Controle sem Fio", 250, 700, new String[]{"Preto", "Branco", "Azul"}),
                    new Tipo("Volante Gamer", 600, 2500, new String[]{"900 graus", "1080 graus"})}),
            new CategoriaSpec("Fones de ouvido", "Audio e Video", "FON", new Tipo[]{
                    new Tipo("Fone Bluetooth", 80, 1800, new String[]{"In-Ear", "Over-Ear", "TWS"}),
                    new Tipo("Fone com Fio", 40, 600, new String[]{"P2", "USB-C"})}),
            new CategoriaSpec("Roteadores", "Redes", "ROT", new Tipo[]{
                    new Tipo("Roteador Wi-Fi 6", 200, 1500, new String[]{"AX1800", "AX3000", "Mesh 2 unidades"}),
                    new Tipo("Roteador Wi-Fi 5", 120, 500, new String[]{"AC1200", "AC1750"})}),
            new CategoriaSpec("Armazenamento", "Computacao", "ARM", new Tipo[]{
                    new Tipo("SSD", 150, 1200, new String[]{"480GB", "1TB", "2TB"}),
                    new Tipo("HD Externo", 250, 900, new String[]{"1TB", "2TB", "5TB"}),
                    new Tipo("Pen Drive", 30, 200, new String[]{"64GB", "128GB", "256GB"}),
                    new Tipo("Cartao de Memoria", 40, 300, new String[]{"128GB", "256GB"})})
    };

    /** Produtos novos, sem venda ate 31/10/2026 (serve para a consulta JPQL de "nunca pedidos"). */
    private static final Set<Integer> SEM_VENDAS = Set.of(93, 96, 97, 99);

    /** Preferencia de categoria por segmento: 0 = frequente, 1 = regular, 2 = ocasional. */
    private static final double[][] PESO_CATEGORIA = {
            {14, 16, 10, 8, 12, 8, 10, 6, 6, 10},
            {16, 10, 8, 14, 8, 8, 6, 12, 8, 10},
            {12, 4, 4, 24, 4, 6, 2, 26, 10, 8}
    };
    private static final double[] PESO_CLIENTE_POR_SEGMENTO = {8, 3, 1};

    private static final String[] NOMES = {
            "Ana", "Beatriz", "Camila", "Carla", "Daniela", "Eduarda", "Fernanda", "Gabriela", "Helena",
            "Isabela", "Juliana", "Larissa", "Leticia", "Luciana", "Mariana", "Patricia", "Paula", "Rafaela",
            "Renata", "Tatiane", "Vanessa", "Aline", "Bruna", "Carolina", "Debora",
            "Andre", "Bruno", "Caio", "Carlos", "Daniel", "Eduardo", "Felipe", "Gabriel", "Gustavo",
            "Henrique", "Joao", "Jose", "Lucas", "Luiz", "Marcelo", "Marcos", "Mateus", "Pedro", "Rafael",
            "Rodrigo", "Thiago", "Vinicius", "Victor", "Fabio", "Diego"
    };

    private static final String[] SOBRENOMES = {
            "Silva", "Santos", "Oliveira", "Souza", "Rodrigues", "Ferreira", "Alves", "Pereira", "Lima",
            "Gomes", "Costa", "Ribeiro", "Martins", "Carvalho", "Almeida", "Lopes", "Soares", "Fernandes",
            "Vieira", "Barbosa", "Rocha", "Dias", "Nascimento", "Andrade", "Moreira", "Nunes", "Marques",
            "Machado", "Mendes", "Freitas", "Cardoso", "Ramos", "Goncalves", "Santana", "Teixeira",
            "Araujo", "Pinto", "Correia", "Cavalcante", "Monteiro"
    };

    private static final String[] RUAS = {
            "Rua das Palmeiras", "Av. Sete de Setembro", "Rua Bahia", "Rua do Comercio", "Av. Oceanica",
            "Rua Chile", "Av. Paralela", "Rua da Paz", "Rua Sao Jorge", "Av. Brasil", "Rua das Acacias",
            "Travessa Santa Luzia", "Rua Rio Branco", "Av. Atlantica", "Rua Minas Gerais", "Rua Piaui",
            "Av. Beira Mar", "Rua Boa Vista", "Rua Sergipe", "Rua XV de Novembro"
    };

    private static final String[] CIDADES = {
            "Salvador", "Feira de Santana", "Lauro de Freitas", "Camacari", "Sao Paulo", "Recife", "Aracaju"
    };
    private static final String[] UFS = {"BA", "BA", "BA", "BA", "SP", "PE", "SE"};
    private static final String[] DDDS = {"71", "75", "71", "71", "11", "81", "79"};
    private static final double[] PESO_CIDADE = {38, 12, 10, 8, 14, 10, 8};

    private static final String[] DOMINIOS = {"example.com", "example.org", "example.net"};

    private static final LojaDado[] LOJAS_FIXAS = {
            new LojaDado("Central Eletro Online", "Av. Tancredo Neves, 1632", "Salvador", "BA", CanalVenda.ONLINE),
            new LojaDado("Eletro Feira de Santana", "Av. Getulio Vargas, 540", "Feira de Santana", "BA", CanalVenda.FISICA),
            new LojaDado("Eletro Lauro de Freitas", "Estrada do Coco, 2210", "Lauro de Freitas", "BA", CanalVenda.FISICA),
            new LojaDado("Eletro Camacari", "Av. Jorge Amado, 87", "Camacari", "BA", CanalVenda.FISICA),
            new LojaDado("Eletro Sao Paulo Paulista", "Av. Paulista, 1578", "Sao Paulo", "SP", CanalVenda.FISICA)
    };

    private static final double[] FATOR_ANO = {0.70, 1.00, 1.30};            // 2024, 2025, 2026
    private static final double[] FATOR_MES = {0.85, 0.80, 0.95, 0.95, 1.25, 1.05,
            0.95, 1.00, 1.00, 1.10, 1.55, 1.45};

    private final Random aleatorio = new Random(SEMENTE);

    private GeradorDados() {
    }

    /** Gera sempre a mesma massa (semente fixa). */
    public static Massa gerar() {
        return new GeradorDados().construir();
    }

    // ----------------------------------------------------------------- construcao

    private Massa construir() {
        List<LojaDado> lojas = List.of(LOJAS_FIXAS);

        List<CategoriaDado> categorias = new ArrayList<>();
        for (CategoriaSpec spec : CATEGORIAS) {
            categorias.add(new CategoriaDado(spec.nome(), spec.departamento()));
        }

        List<ProdutoDado> produtos = gerarProdutos();
        List<ClienteDado> clientes = gerarClientes();
        List<FuncionarioDado> funcionarios = gerarFuncionarios();
        List<PedidoDado> pedidos = gerarPedidos(produtos, clientes);

        return new Massa(lojas, categorias, produtos, clientes, funcionarios, pedidos);
    }

    private List<ProdutoDado> gerarProdutos() {
        List<ProdutoDado> produtos = new ArrayList<>();
        Set<String> nomesUsados = new HashSet<>();
        for (int i = 0; i < PRODUTOS; i++) {
            int indiceCategoria = i % CATEGORIAS.length;
            int rank = i / CATEGORIAS.length;
            CategoriaSpec spec = CATEGORIAS[indiceCategoria];
            Tipo tipo = spec.tipos()[rank % spec.tipos().length];
            String marca = MARCAS[aleatorio.nextInt(MARCAS.length)];
            String variante = tipo.variantes()[aleatorio.nextInt(tipo.variantes().length)];

            String nome;
            do {
                String serie = (char) ('A' + aleatorio.nextInt(26)) + String.valueOf(10 + aleatorio.nextInt(90));
                nome = "%s %s %s %s".formatted(tipo.prefixo(), marca, serie, variante);
            } while (!nomesUsados.add(nome));

            int base = tipo.minimo() + aleatorio.nextInt(tipo.maximo() - tipo.minimo() + 1);
            long centavos = (base / 10) * 10L * 100L - 10L; // sempre termina em ,90
            BigDecimal preco = BigDecimal.valueOf(centavos, 2);

            String sku = "%s-%s-%04d".formatted(spec.sigla(), marca.substring(0, 3).toUpperCase(), i + 1);
            produtos.add(new ProdutoDado(sku, nome, preco, indiceCategoria));
        }
        return produtos;
    }

    private List<ClienteDado> gerarClientes() {
        List<ClienteDado> clientes = new ArrayList<>();
        Set<String> cpfs = new HashSet<>();
        double[] cumulativoCidade = acumular(PESO_CIDADE);
        for (int i = 0; i < CLIENTES; i++) {
            String primeiro = NOMES[aleatorio.nextInt(NOMES.length)];
            String sobrenome1 = SOBRENOMES[aleatorio.nextInt(SOBRENOMES.length)];
            String sobrenome2 = SOBRENOMES[aleatorio.nextInt(SOBRENOMES.length)];
            String nome = primeiro + " " + sobrenome1 + (sobrenome1.equals(sobrenome2) ? "" : " " + sobrenome2);
            String email = "%s.%s%d@%s".formatted(primeiro.toLowerCase(), sobrenome1.toLowerCase(), i + 1,
                    DOMINIOS[aleatorio.nextInt(DOMINIOS.length)]);

            String cpf;
            do {
                cpf = gerarCpf();
            } while (!cpfs.add(cpf));

            int cidade = sortear(cumulativoCidade);
            String logradouro = "%s, %d".formatted(RUAS[aleatorio.nextInt(RUAS.length)], 1 + aleatorio.nextInt(2999));
            String telefone = DDDS[cidade] + "9" + "%08d".formatted(aleatorio.nextInt(100_000_000));

            double r = aleatorio.nextDouble();
            int segmento = r < 0.12 ? 0 : (r < 0.50 ? 1 : 2);
            boolean marketing = aleatorio.nextDouble() < 0.55;

            clientes.add(new ClienteDado(nome, email, cpf, logradouro, CIDADES[cidade], UFS[cidade],
                    telefone, marketing, segmento));
        }
        return clientes;
    }

    private List<FuncionarioDado> gerarFuncionarios() {
        List<FuncionarioDado> funcionarios = new ArrayList<>();
        for (int i = 0; i < LOJAS; i++) {
            String primeiro = NOMES[aleatorio.nextInt(NOMES.length)];
            String sobrenome = SOBRENOMES[aleatorio.nextInt(SOBRENOMES.length)];
            LojaDado loja = LOJAS_FIXAS[i];
            funcionarios.add(new FuncionarioDado(
                    primeiro + " " + sobrenome,
                    "%s.%s.mat%d@example.com".formatted(primeiro.toLowerCase(), sobrenome.toLowerCase(), i + 1),
                    "MAT-%03d".formatted(i + 1),
                    "%s, %d".formatted(RUAS[aleatorio.nextInt(RUAS.length)], 1 + aleatorio.nextInt(2999)),
                    loja.cidade(), loja.uf(), i));
        }
        return funcionarios;
    }

    private List<PedidoDado> gerarPedidos(List<ProdutoDado> produtos, List<ClienteDado> clientes) {
        // Calendario com sazonalidade
        int dias = (int) ChronoUnit.DAYS.between(DATA_INICIAL, DATA_LIMITE);
        double[] pesoDia = new double[dias];
        for (int d = 0; d < dias; d++) {
            LocalDate data = DATA_INICIAL.plusDays(d);
            double peso = FATOR_ANO[data.getYear() - 2024] * FATOR_MES[data.getMonthValue() - 1];
            if (data.getMonthValue() == 11 && data.getDayOfMonth() >= 20) {
                peso *= 1.8; // Black Friday
            }
            if (data.getDayOfWeek() == DayOfWeek.SATURDAY || data.getDayOfWeek() == DayOfWeek.SUNDAY) {
                peso *= 0.9;
            }
            pesoDia[d] = peso;
        }
        double[] cumulativoDia = acumular(pesoDia);

        // Clientes ponderados pelo segmento
        double[] pesoCliente = new double[clientes.size()];
        for (int i = 0; i < pesoCliente.length; i++) {
            pesoCliente[i] = PESO_CLIENTE_POR_SEGMENTO[clientes.get(i).segmento()];
        }
        double[] cumulativoCliente = acumular(pesoCliente);

        // Produtos por categoria, com popularidade decrescente no ranking
        List<List<Integer>> porCategoria = new ArrayList<>();
        for (int c = 0; c < CATEGORIAS.length; c++) {
            porCategoria.add(new ArrayList<>());
        }
        for (int i = 0; i < produtos.size(); i++) {
            porCategoria.get(produtos.get(i).categoriaIndice()).add(i);
        }
        double[][] cumulativoProdutoPorCategoria = new double[CATEGORIAS.length][];
        for (int c = 0; c < CATEGORIAS.length; c++) {
            List<Integer> lista = porCategoria.get(c);
            double[] pesos = new double[lista.size()];
            for (int r = 0; r < pesos.length; r++) {
                pesos[r] = SEM_VENDAS.contains(lista.get(r)) ? 0.0 : 1.0 / (r + 1);
            }
            cumulativoProdutoPorCategoria[c] = acumular(pesos);
        }
        double[][] cumulativoCategoriaPorSegmento = new double[3][];
        for (int s = 0; s < 3; s++) {
            cumulativoCategoriaPorSegmento[s] = acumular(PESO_CATEGORIA[s]);
        }

        List<PedidoDado> pedidos = new ArrayList<>();
        for (int n = 0; n < PEDIDOS; n++) {
            int indiceCliente = sortear(cumulativoCliente);
            ClienteDado cliente = clientes.get(indiceCliente);
            int indiceLoja = escolherLoja(cliente);

            int dia = sortear(cumulativoDia);
            LocalDate data = DATA_INICIAL.plusDays(dia);
            boolean online = LOJAS_FIXAS[indiceLoja].canal() == CanalVenda.ONLINE;
            int hora = online ? 8 + aleatorio.nextInt(15) : 9 + aleatorio.nextInt(12);
            LocalDateTime dataHora = data.atTime(hora, aleatorio.nextInt(60));

            FormaPagamento forma = escolherForma();
            BigDecimal taxaDesconto = taxaDesconto(data, forma);

            int quantidadeItens = quantidadeDeItens();
            Set<Integer> usados = new HashSet<>();
            List<ItemDado> itens = new ArrayList<>();
            while (itens.size() < quantidadeItens) {
                int categoria = sortear(cumulativoCategoriaPorSegmento[cliente.segmento()]);
                List<Integer> candidatos = porCategoria.get(categoria);
                int produtoIndice = candidatos.get(sortear(cumulativoProdutoPorCategoria[categoria]));
                if (!usados.add(produtoIndice)) {
                    continue;
                }
                ProdutoDado produto = produtos.get(produtoIndice);
                int quantidade = quantidadeDoItem(categoria);
                BigDecimal bruto = produto.preco().multiply(BigDecimal.valueOf(quantidade));
                BigDecimal desconto = bruto.multiply(taxaDesconto).setScale(2, RoundingMode.HALF_UP);
                itens.add(new ItemDado(produtoIndice, quantidade, produto.preco(), desconto));
            }

            StatusPedido status = escolherStatus(data);
            PagamentoDado pagamento = null;
            if (status != StatusPedido.CRIADO && status != StatusPedido.CANCELADO) {
                BigDecimal total = itens.stream()
                        .map(i -> i.precoUnitario().multiply(BigDecimal.valueOf(i.quantidade())).subtract(i.desconto()))
                        .reduce(BigDecimal.ZERO, BigDecimal::add);
                LocalDateTime dataPagamento = forma == FormaPagamento.BOLETO
                        ? dataHora.plusDays(1 + aleatorio.nextInt(3))
                        : dataHora.plusMinutes(1 + aleatorio.nextInt(20));
                pagamento = new PagamentoDado(forma, total, dataPagamento);
            }
            pedidos.add(new PedidoDado(dataHora, status, indiceCliente, indiceLoja, itens, pagamento));
        }
        return pedidos;
    }

    // ----------------------------------------------------------------- regras de negocio simuladas

    /** Clientes de fora de BA/SP compram quase sempre online; os demais, 45% online. */
    private int escolherLoja(ClienteDado cliente) {
        boolean foraDasLojas = !cliente.uf().equals("BA") && !cliente.uf().equals("SP");
        if (aleatorio.nextDouble() < (foraDasLojas ? 0.92 : 0.45)) {
            return 0;
        }
        double r = aleatorio.nextDouble();
        if (cliente.uf().equals("SP") && r < 0.7) {
            return 4;
        }
        return r < 0.30 ? 1 : (r < 0.60 ? 2 : (r < 0.85 ? 3 : 4));
    }

    private FormaPagamento escolherForma() {
        double r = aleatorio.nextDouble();
        if (r < 0.38) {
            return FormaPagamento.PIX;
        }
        if (r < 0.80) {
            return FormaPagamento.CARTAO_CREDITO;
        }
        return r < 0.92 ? FormaPagamento.CARTAO_DEBITO : FormaPagamento.BOLETO;
    }

    /** Black Friday (20 a 30/11): 10%; PIX nos demais periodos: 3%. */
    private static BigDecimal taxaDesconto(LocalDate data, FormaPagamento forma) {
        if (data.getMonthValue() == 11 && data.getDayOfMonth() >= 20) {
            return new BigDecimal("0.10");
        }
        return forma == FormaPagamento.PIX ? new BigDecimal("0.03") : BigDecimal.ZERO;
    }

    private int quantidadeDeItens() {
        double r = aleatorio.nextDouble();
        return r < 0.55 ? 1 : (r < 0.80 ? 2 : (r < 0.92 ? 3 : 4));
    }

    /** Categorias baratas (perifericos, fones, roteadores, armazenamento) vendem mais de 1 unidade. */
    private int quantidadeDoItem(int categoria) {
        boolean barata = categoria == 3 || categoria == 7 || categoria == 8 || categoria == 9;
        double r = aleatorio.nextDouble();
        if (barata) {
            return r < 0.70 ? 1 : (r < 0.92 ? 2 : 3);
        }
        return r < 0.90 ? 1 : 2;
    }

    /** Status coerente com a idade do pedido em relacao ao fim do periodo. */
    private StatusPedido escolherStatus(LocalDate data) {
        long idade = ChronoUnit.DAYS.between(data, DATA_LIMITE);
        double r = aleatorio.nextDouble();
        if (idade <= 2) {
            return r < 0.20 ? StatusPedido.CRIADO : (r < 0.60 ? StatusPedido.PAGO
                    : (r < 0.90 ? StatusPedido.ENVIADO : StatusPedido.CANCELADO));
        }
        if (idade <= 7) {
            return r < 0.10 ? StatusPedido.PAGO : (r < 0.60 ? StatusPedido.ENVIADO
                    : (r < 0.90 ? StatusPedido.ENTREGUE : StatusPedido.CANCELADO));
        }
        if (idade <= 20) {
            return r < 0.15 ? StatusPedido.ENVIADO : (r < 0.93 ? StatusPedido.ENTREGUE : StatusPedido.CANCELADO);
        }
        return r < 0.94 ? StatusPedido.ENTREGUE : StatusPedido.CANCELADO;
    }

    // ----------------------------------------------------------------- utilitarios

    private String gerarCpf() {
        int[] d = new int[11];
        do {
            for (int i = 0; i < 9; i++) {
                d[i] = aleatorio.nextInt(10);
            }
        } while (todosIguais(d, 9));
        d[9] = digitoVerificador(d, 9);
        d[10] = digitoVerificador(d, 10);
        StringBuilder sb = new StringBuilder(11);
        for (int digito : d) {
            sb.append(digito);
        }
        return sb.toString();
    }

    private static boolean todosIguais(int[] d, int n) {
        for (int i = 1; i < n; i++) {
            if (d[i] != d[0]) {
                return false;
            }
        }
        return true;
    }

    private static int digitoVerificador(int[] d, int n) {
        int soma = 0;
        for (int i = 0; i < n; i++) {
            soma += d[i] * (n + 1 - i);
        }
        int resto = (soma * 10) % 11;
        return resto == 10 ? 0 : resto;
    }

    private static double[] acumular(double[] pesos) {
        double[] cumulativo = new double[pesos.length];
        double soma = 0;
        for (int i = 0; i < pesos.length; i++) {
            soma += pesos[i];
            cumulativo[i] = soma;
        }
        return cumulativo;
    }

    /** Sorteio ponderado por busca binaria no vetor de pesos acumulados. */
    private int sortear(double[] cumulativo) {
        double alvo = aleatorio.nextDouble() * cumulativo[cumulativo.length - 1];
        int baixo = 0;
        int alto = cumulativo.length - 1;
        while (baixo < alto) {
            int meio = (baixo + alto) >>> 1;
            if (cumulativo[meio] > alvo) {
                alto = meio;
            } else {
                baixo = meio + 1;
            }
        }
        return baixo;
    }
}
