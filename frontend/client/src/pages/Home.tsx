import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import WalletConnect from "@/components/WalletConnect";
import { useWeb3 } from "@/contexts/Web3Context";
import { EXAMPLE_VAULTS } from "@/lib/contracts";
import { Link } from "wouter";
import { TrendingUp, Lock, Zap, Shield, ArrowRight } from "lucide-react";

export default function Home() {
  const { account } = useWeb3();

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-background to-accent/5">
      {/* Header */}
      <header className="border-b border-border/40 backdrop-blur-sm bg-background/80 sticky top-0 z-50">
        <div className="container mx-auto px-4 py-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <Shield className="h-8 w-8 text-primary" />
            <h1 className="text-2xl font-bold bg-gradient-to-r from-primary to-primary/60 bg-clip-text text-transparent">
              DeFi Vaults
            </h1>
          </div>
          <nav className="hidden md:flex items-center gap-6">
            <Link href="/">
              <a className="text-sm font-medium hover:text-primary transition-colors">Vaults</a>
            </Link>
            {account && (
              <>
                <Link href="/dashboard">
                  <a className="text-sm font-medium hover:text-primary transition-colors">Dashboard</a>
                </Link>
                <Link href="/staking">
                  <a className="text-sm font-medium hover:text-primary transition-colors">Staking</a>
                </Link>
              </>
            )}
          </nav>
          <WalletConnect />
        </div>
      </header>

      {/* Hero Section */}
      <section className="container mx-auto px-4 py-16 md:py-24">
        <div className="max-w-4xl mx-auto text-center space-y-6">
          <Badge variant="outline" className="mb-4">
            <Zap className="h-3 w-3 mr-1" />
            Alimenté par des stratégies de trading IA
          </Badge>
          <h2 className="text-4xl md:text-6xl font-bold tracking-tight">
            Générez des rendements{" "}
            <span className="bg-gradient-to-r from-primary to-primary/60 bg-clip-text text-transparent">
              automatiquement
            </span>
          </h2>
          <p className="text-xl text-muted-foreground max-w-2xl mx-auto">
            Déposez vos fonds dans des vaults sécurisés gérés par des algorithmes de trading avancés.
            Transparence totale, sécurité maximale.
          </p>
          {!account && (
            <div className="pt-4">
              <WalletConnect />
            </div>
          )}
        </div>
      </section>

      {/* Features */}
      <section className="container mx-auto px-4 py-12">
        <div className="grid md:grid-cols-3 gap-6 max-w-5xl mx-auto">
          <Card className="border-border/50">
            <CardHeader>
              <Shield className="h-10 w-10 text-primary mb-2" />
              <CardTitle>Sécurité Maximale</CardTitle>
            </CardHeader>
            <CardContent>
              <p className="text-sm text-muted-foreground">
                Circuit breaker automatique, surveillance continue et audits de sécurité rigoureux.
              </p>
            </CardContent>
          </Card>
          <Card className="border-border/50">
            <CardHeader>
              <TrendingUp className="h-10 w-10 text-primary mb-2" />
              <CardTitle>Rendements Optimisés</CardTitle>
            </CardHeader>
            <CardContent>
              <p className="text-sm text-muted-foreground">
                Des stratégies de trading algorithmique conçues pour maximiser vos profits.
              </p>
            </CardContent>
          </Card>
          <Card className="border-border/50">
            <CardHeader>
              <Lock className="h-10 w-10 text-primary mb-2" />
              <CardTitle>Transparence Totale</CardTitle>
            </CardHeader>
            <CardContent>
              <p className="text-sm text-muted-foreground">
                Toutes les transactions sont enregistrées sur la blockchain pour une traçabilité complète.
              </p>
            </CardContent>
          </Card>
        </div>
      </section>

      {/* Vaults List */}
      <section className="container mx-auto px-4 py-12">
        <div className="max-w-5xl mx-auto">
          <h3 className="text-3xl font-bold mb-8">Vaults Disponibles</h3>
          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
            {EXAMPLE_VAULTS.map((vault) => (
              <Card key={vault.address} className="border-border/50 hover:border-primary/50 transition-all">
                <CardHeader>
                  <div className="flex items-start justify-between">
                    <div>
                      <CardTitle className="text-xl">{vault.name}</CardTitle>
                      <CardDescription className="mt-1">{vault.strategy}</CardDescription>
                    </div>
                    <Badge variant="secondary" className="text-lg font-bold">
                      {vault.apy}%
                    </Badge>
                  </div>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="flex items-center justify-between text-sm">
                    <span className="text-muted-foreground">APY Cible</span>
                    <span className="font-semibold text-primary">{vault.apy}%</span>
                  </div>
                  <div className="flex items-center justify-between text-sm">
                    <span className="text-muted-foreground">Période de Lock</span>
                    <span className="font-medium">{vault.lockPeriod} jours</span>
                  </div>
                  <div className="pt-2">
                    <div className="text-xs text-muted-foreground mb-1">Adresse du Vault</div>
                    <div className="text-xs font-mono bg-muted/50 p-2 rounded">
                      {vault.address.substring(0, 10)}...{vault.address.substring(vault.address.length - 8)}
                    </div>
                  </div>
                </CardContent>
                <CardFooter>
                  <Link href={`/vault/${vault.address}`}>
                    <Button className="w-full gap-2" disabled={!account}>
                      {account ? (
                        <>
                          Voir Détails
                          <ArrowRight className="h-4 w-4" />
                        </>
                      ) : (
                        "Connectez votre wallet"
                      )}
                    </Button>
                  </Link>
                </CardFooter>
              </Card>
            ))}
          </div>
        </div>
      </section>

      {/* Footer */}
      <footer className="border-t border-border/40 mt-24">
        <div className="container mx-auto px-4 py-8">
          <div className="flex flex-col md:flex-row items-center justify-between gap-4">
            <div className="flex items-center gap-2">
              <Shield className="h-6 w-6 text-primary" />
              <span className="text-sm text-muted-foreground">
                © 2024 DeFi Vaults. Tous droits réservés.
              </span>
            </div>
            <div className="flex items-center gap-6 text-sm text-muted-foreground">
              <a href="#" className="hover:text-primary transition-colors">Documentation</a>
              <a href="#" className="hover:text-primary transition-colors">GitHub</a>
              <a href="#" className="hover:text-primary transition-colors">Support</a>
            </div>
          </div>
        </div>
      </footer>
    </div>
  );
}
