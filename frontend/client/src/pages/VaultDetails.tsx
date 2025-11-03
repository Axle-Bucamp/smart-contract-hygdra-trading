import { useState, useEffect } from "react";
import { useRoute, Link } from "wouter";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Badge } from "@/components/ui/badge";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import WalletConnect from "@/components/WalletConnect";
import { useWeb3 } from "@/contexts/Web3Context";
import { EXAMPLE_VAULTS } from "@/lib/contracts";
import { ArrowLeft, TrendingUp, Lock, Users, DollarSign, AlertCircle } from "lucide-react";
import { toast } from "sonner";

export default function VaultDetails() {
  const [, params] = useRoute("/vault/:address");
  const { account, signer } = useWeb3();
  const [depositAmount, setDepositAmount] = useState("");
  const [withdrawAmount, setWithdrawAmount] = useState("");
  const [isDepositing, setIsDepositing] = useState(false);
  const [isWithdrawing, setIsWithdrawing] = useState(false);

  const vault = EXAMPLE_VAULTS.find((v) => v.address === params?.address);

  if (!vault) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-center">
          <h2 className="text-2xl font-bold mb-4">Vault non trouvé</h2>
          <Link href="/">
            <Button>Retour à l'accueil</Button>
          </Link>
        </div>
      </div>
    );
  }

  const handleDeposit = async () => {
    if (!signer || !depositAmount) {
      toast.error("Veuillez connecter votre wallet et entrer un montant");
      return;
    }

    setIsDepositing(true);
    try {
      // TODO: Implémenter la logique de dépôt avec le contrat
      toast.success(`Dépôt de ${depositAmount} ETH en cours...`);
      setDepositAmount("");
    } catch (error: any) {
      console.error("Error depositing:", error);
      toast.error(error.message || "Erreur lors du dépôt");
    } finally {
      setIsDepositing(false);
    }
  };

  const handleWithdraw = async () => {
    if (!signer || !withdrawAmount) {
      toast.error("Veuillez connecter votre wallet et entrer un montant");
      return;
    }

    setIsWithdrawing(true);
    try {
      // TODO: Implémenter la logique de retrait avec le contrat
      toast.success(`Retrait de ${withdrawAmount} ETH en cours...`);
      setWithdrawAmount("");
    } catch (error: any) {
      console.error("Error withdrawing:", error);
      toast.error(error.message || "Erreur lors du retrait");
    } finally {
      setIsWithdrawing(false);
    }
  };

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
          {/* Vault Header */}
          <div className="mb-8">
            <div className="flex items-start justify-between mb-4">
              <div>
                <h1 className="text-4xl font-bold mb-2">{vault.name}</h1>
                <p className="text-muted-foreground">{vault.strategy}</p>
              </div>
              <Badge variant="secondary" className="text-2xl font-bold px-4 py-2">
                {vault.apy}% APY
              </Badge>
            </div>
            <div className="text-sm text-muted-foreground font-mono bg-muted/50 p-3 rounded">
              {vault.address}
            </div>
          </div>

          {/* Stats Grid */}
          <div className="grid md:grid-cols-4 gap-4 mb-8">
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <TrendingUp className="h-4 w-4" />
                  APY Cible
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold text-primary">{vault.apy}%</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Lock className="h-4 w-4" />
                  Période de Lock
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">{vault.lockPeriod} jours</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <DollarSign className="h-4 w-4" />
                  TVL
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">1,234 ETH</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Users className="h-4 w-4" />
                  Utilisateurs
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">42</div>
              </CardContent>
            </Card>
          </div>

          {/* Main Content */}
          <div className="grid md:grid-cols-3 gap-6">
            {/* Deposit/Withdraw */}
            <div className="md:col-span-2">
              <Card>
                <CardHeader>
                  <CardTitle>Gérer vos fonds</CardTitle>
                  <CardDescription>Déposez ou retirez vos ETH de ce vault</CardDescription>
                </CardHeader>
                <CardContent>
                  <Tabs defaultValue="deposit">
                    <TabsList className="grid w-full grid-cols-2">
                      <TabsTrigger value="deposit">Dépôt</TabsTrigger>
                      <TabsTrigger value="withdraw">Retrait</TabsTrigger>
                    </TabsList>
                    <TabsContent value="deposit" className="space-y-4">
                      <div className="space-y-2">
                        <Label htmlFor="deposit-amount">Montant (ETH)</Label>
                        <Input
                          id="deposit-amount"
                          type="number"
                          placeholder="0.0"
                          value={depositAmount}
                          onChange={(e) => setDepositAmount(e.target.value)}
                          step="0.01"
                          min="0"
                        />
                        <p className="text-xs text-muted-foreground">
                          Minimum: 0.1 ETH • Maximum: 100 ETH
                        </p>
                      </div>
                      <Button
                        onClick={handleDeposit}
                        disabled={!account || isDepositing || !depositAmount}
                        className="w-full"
                      >
                        {isDepositing ? "Dépôt en cours..." : "Déposer"}
                      </Button>
                    </TabsContent>
                    <TabsContent value="withdraw" className="space-y-4">
                      <div className="space-y-2">
                        <Label htmlFor="withdraw-amount">Montant (ETH)</Label>
                        <Input
                          id="withdraw-amount"
                          type="number"
                          placeholder="0.0"
                          value={withdrawAmount}
                          onChange={(e) => setWithdrawAmount(e.target.value)}
                          step="0.01"
                          min="0"
                        />
                        <p className="text-xs text-muted-foreground">
                          Votre solde: 0 ETH
                        </p>
                      </div>
                      <Button
                        onClick={handleWithdraw}
                        disabled={!account || isWithdrawing || !withdrawAmount}
                        className="w-full"
                        variant="outline"
                      >
                        {isWithdrawing ? "Retrait en cours..." : "Retirer"}
                      </Button>
                    </TabsContent>
                  </Tabs>
                </CardContent>
              </Card>
            </div>

            {/* Info Sidebar */}
            <div className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle className="text-lg">Votre Position</CardTitle>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Déposé</span>
                    <span className="font-medium">0 ETH</span>
                  </div>
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Valeur actuelle</span>
                    <span className="font-medium">0 ETH</span>
                  </div>
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Profit/Perte</span>
                    <span className="font-medium text-green-500">+0 ETH</span>
                  </div>
                </CardContent>
              </Card>

              <Card className="border-orange-500/50 bg-orange-500/5">
                <CardHeader>
                  <CardTitle className="text-lg flex items-center gap-2">
                    <AlertCircle className="h-5 w-5 text-orange-500" />
                    Avertissement
                  </CardTitle>
                </CardHeader>
                <CardContent>
                  <p className="text-sm text-muted-foreground">
                    Les fonds déposés sont verrouillés pendant {vault.lockPeriod} jours.
                    Le trading comporte des risques. Ne déposez que ce que vous pouvez vous permettre de perdre.
                  </p>
                </CardContent>
              </Card>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
