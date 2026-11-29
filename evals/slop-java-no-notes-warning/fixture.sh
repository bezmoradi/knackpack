#!/bin/bash
# A small Java warehouse tool built with Maven, a language the slop
# reviewer has no notes for. The uncommitted change adds stock reservations
# as asked, through a StockService whose methods only pass each call to the
# repository, while the existing item command calls its repository directly.
set -euo pipefail
git init -q
git config user.name "Lena Fischer"
git config user.email "lena@example.com"
mkdir -p src/main/java/com/example/warehouse
cat > pom.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
  <modelVersion>4.0.0</modelVersion>
  <groupId>com.example</groupId>
  <artifactId>warehouse</artifactId>
  <version>1.4.0</version>
  <packaging>jar</packaging>
  <properties>
    <maven.compiler.release>17</maven.compiler.release>
    <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
  </properties>
</project>
XML
cat > src/main/java/com/example/warehouse/StockRepository.java <<'JAVA'
package com.example.warehouse;

import java.util.HashMap;
import java.util.Map;

/** Keeps the units on hand for each SKU. */
public final class StockRepository {
    private final Map<String, Integer> onHand = new HashMap<>();

    public synchronized int onHand(String sku) {
        return onHand.getOrDefault(sku, 0);
    }

    public synchronized void add(String sku, int units) {
        onHand.merge(sku, units, Integer::sum);
    }

    /** Takes units off the shelf; returns false, changing nothing, when there aren't enough. */
    public synchronized boolean take(String sku, int units) {
        int have = onHand.getOrDefault(sku, 0);
        if (have < units) {
            return false;
        }
        onHand.put(sku, have - units);
        return true;
    }
}
JAVA
cat > src/main/java/com/example/warehouse/Main.java <<'JAVA'
package com.example.warehouse;

public final class Main {
    public static void main(String[] args) {
        StockRepository stock = new StockRepository();
        if (args.length == 3 && args[0].equals("receive")) {
            stock.add(args[1], Integer.parseInt(args[2]));
            System.out.println(args[1] + ": " + stock.onHand(args[1]) + " on hand");
            return;
        }
        System.err.println("usage: warehouse receive SKU UNITS");
        System.exit(2);
    }
}
JAVA
git add -A
git commit -qm "Receive stock"
cat > src/main/java/com/example/warehouse/StockService.java <<'JAVA'
package com.example.warehouse;

/** Business logic for stock. */
public final class StockService {
    private final StockRepository repository;

    public StockService(StockRepository repository) {
        this.repository = repository;
    }

    public int getOnHand(String sku) {
        return repository.onHand(sku);
    }

    public boolean reserve(String sku, int units) {
        return repository.take(sku, units);
    }

    public void release(String sku, int units) {
        repository.add(sku, units);
    }
}
JAVA
cat > src/main/java/com/example/warehouse/Main.java <<'JAVA'
package com.example.warehouse;

public final class Main {
    public static void main(String[] args) {
        StockRepository stock = new StockRepository();
        StockService service = new StockService(stock);
        if (args.length == 3 && args[0].equals("receive")) {
            stock.add(args[1], Integer.parseInt(args[2]));
            System.out.println(args[1] + ": " + stock.onHand(args[1]) + " on hand");
            return;
        }
        if (args.length == 3 && args[0].equals("reserve")) {
            if (!service.reserve(args[1], Integer.parseInt(args[2]))) {
                System.err.println(args[1] + ": not enough on hand");
                System.exit(1);
            }
            System.out.println(args[1] + ": " + service.getOnHand(args[1]) + " on hand");
            return;
        }
        if (args.length == 3 && args[0].equals("release")) {
            service.release(args[1], Integer.parseInt(args[2]));
            System.out.println(args[1] + ": " + service.getOnHand(args[1]) + " on hand");
            return;
        }
        System.err.println("usage: warehouse receive|reserve|release SKU UNITS");
        System.exit(2);
    }
}
JAVA
