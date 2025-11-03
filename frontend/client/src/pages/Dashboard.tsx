import { Link } from "wouter";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import WalletConnect from "@/components/WalletConnect";
import { useWeb3 } from "@/contexts/Web3Context";
import { ArrowLeft, TrendingUp, Wallet, Clock, DollarSign } from "lucide-react";

export default function Dashboard() {
  const { account, balance } = useWeb3();

  if (!account) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-center space-y-4">
          <h2 className="text-2xl font-bold">Connectez votre wallet</h2>
          <p className="text-muted-foreground">Vous devez connecter votre wallet pour accéder au dashboard</p>
          <WalletConnect />
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-background to-accent/5">
      {/* Header */}
      <header className="border-b border-border/40 backdrop-blur-sm bg-background/80 sticky top-0 z-50">
        <div className="container mx-auto px-4 py-4 flex items-center justify-between">
          <Link href="/">
            <Button variant="ghost" className="gap-2">
              <ArrowLeft className="h-4 w-4" />
              Retour
            </Button>
          </Link>
          <WalletConnect />
        </div>
      </header>

      <div className="container mx-auto px-4 py-8">
        <div className="max-w-6xl mx-auto">
          {/* Page Header */}
          <div className="mb-8">
            <h1 className="text-4xl font-bold mb-2">Mon Dashboard</h1>
            <p className="text-muted-foreground">Aperçu de vos investissements et performances</p>
          </div>

          {/* Overview Cards */}
          <div className="grid md:grid-cols-4 gap-4 mb-8">
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Wallet className="h-4 w-4" />
                  Solde Wallet
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">{parseFloat(balance).toFixed(4)} ETH</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <DollarSign className="h-4 w-4" />
                  Total Investi
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">0 ETH</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <TrendingUp className="h-4 w-4" />
                  Profit Total
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold text-green-500">+0 ETH</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Clock className="h-4 w-4" />
                  Vaults Actifs
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">0</div>
              </CardContent>
            </Card>
          </div>

          {/* Active Positions */}
          <Card className="mb-8">
            <CardHeader>
              <CardTitle>Positions Actives</CardTitle>
              <CardDescription>Vos investissements dans les différents vaults</CardDescription>
            </CardHeader>
            <CardContent>
              <div className="text-center py-12 text-muted-foreground">
                <p>Vous n'avez pas encore de positions actives</p>
                <Link href="/">
                  <Button className="mt-4">Explorer les Vaults</Button>
                </Link>
              </div>
            </CardContent>
          </Card>

          {/* Transaction History */}
          <Card>
            <CardHeader>
              <CardTitle>Historique des Transactions</CardTitle>
              <CardDescription>Vos dernières transactions</CardDescription>
            </CardHeader>
            <CardContent>
              <div className="text-center py-12 text-muted-foreground">
                <p>Aucune transaction pour le moment</p>
              </div>
            </CardContent>
          </Card>
        </div>
      </div>
    </div>
  );
}
