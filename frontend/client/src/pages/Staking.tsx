import { useState } from "react";
import { Link } from "wouter";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { Badge } from "@/components/ui/badge";
import WalletConnect from "@/components/WalletConnect";
import { useWeb3 } from "@/contexts/Web3Context";
import { ArrowLeft, Coins, TrendingUp, Lock, Flame } from "lucide-react";
import { toast } from "sonner";

export default function Staking() {
  const { account, signer } = useWeb3();
  const [stakeAmount, setStakeAmount] = useState("");
  const [stakeDuration, setStakeDuration] = useState("90");
  const [unstakeAmount, setUnstakeAmount] = useState("");
  const [isStaking, setIsStaking] = useState(false);
  const [isUnstaking, setIsUnstaking] = useState(false);

  if (!account) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-center space-y-4">
          <h2 className="text-2xl font-bold">Connectez votre wallet</h2>
          <p className="text-muted-foreground">Vous devez connecter votre wallet pour staker vos VGT</p>
          <WalletConnect />
        </div>
      </div>
    );
  }

  const handleStake = async () => {
    if (!signer || !stakeAmount || !stakeDuration) {
      toast.error("Veuillez entrer un montant et une durée");
      return;
    }

    setIsStaking(true);
    try {
      // TODO: Implémenter la logique de staking avec le contrat
      toast.success(`Staking de ${stakeAmount} VGT pour ${stakeDuration} jours en cours...`);
      setStakeAmount("");
    } catch (error: any) {
      console.error("Error staking:", error);
      toast.error(error.message || "Erreur lors du staking");
    } finally {
      setIsStaking(false);
    }
  };

  const handleUnstake = async () => {
    if (!signer) {
      toast.error("Veuillez connecter votre wallet");
      return;
    }

    setIsUnstaking(true);
    try {
      // TODO: Implémenter la logique d'unstaking avec le contrat
      toast.success("Unstaking en cours...");
    } catch (error: any) {
      console.error("Error unstaking:", error);
      toast.error(error.message || "Erreur lors de l'unstaking");
    } finally {
      setIsUnstaking(false);
    }
  };

  const calculateVotingPower = (amount: number, days: number) => {
    const maxDuration = 4 * 365; // 4 ans
    const multiplier = 4;
    return amount + (amount * days * multiplier) / maxDuration;
  };

  const votingPower = stakeAmount && stakeDuration 
    ? calculateVotingPower(parseFloat(stakeAmount), parseInt(stakeDuration))
    : 0;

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
            <h1 className="text-4xl font-bold mb-2">Staking VGT</h1>
            <p className="text-muted-foreground">
              Stakez vos tokens de gouvernance pour gagner des récompenses et du pouvoir de vote
            </p>
          </div>

          {/* Stats Grid */}
          <div className="grid md:grid-cols-4 gap-4 mb-8">
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Coins className="h-4 w-4" />
                  VGT Disponibles
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">0 VGT</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Lock className="h-4 w-4" />
                  VGT Stakés
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">0 VGT</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <TrendingUp className="h-4 w-4" />
                  Récompenses
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold text-green-500">0 ETH</div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader className="pb-3">
                <CardDescription className="flex items-center gap-2">
                  <Flame className="h-4 w-4" />
                  Tokens Brûlés
                </CardDescription>
              </CardHeader>
              <CardContent>
                <div className="text-2xl font-bold">0 VGT</div>
              </CardContent>
            </Card>
          </div>

          {/* Main Content */}
          <div className="grid md:grid-cols-3 gap-6">
            {/* Stake/Unstake */}
            <div className="md:col-span-2">
              <Card>
                <CardHeader>
                  <CardTitle>Gérer votre stake</CardTitle>
                  <CardDescription>Stakez ou unstakez vos VGT</CardDescription>
                </CardHeader>
                <CardContent>
                  <Tabs defaultValue="stake">
                    <TabsList className="grid w-full grid-cols-2">
                      <TabsTrigger value="stake">Stake</TabsTrigger>
                      <TabsTrigger value="unstake">Unstake</TabsTrigger>
                    </TabsList>
                    <TabsContent value="stake" className="space-y-4">
                      <div className="space-y-2">
                        <Label htmlFor="stake-amount">Montant (VGT)</Label>
                        <Input
                          id="stake-amount"
                          type="number"
                          placeholder="0.0"
                          value={stakeAmount}
                          onChange={(e) => setStakeAmount(e.target.value)}
                          step="0.01"
                          min="0"
                        />
                      </div>
                      <div className="space-y-2">
                        <Label htmlFor="stake-duration">Durée de lock (jours)</Label>
                        <Input
                          id="stake-duration"
                          type="number"
                          placeholder="90"
                          value={stakeDuration}
                          onChange={(e) => setStakeDuration(e.target.value)}
                          step="1"
                          min="7"
                          max="1460"
                        />
                        <p className="text-xs text-muted-foreground">
                          Minimum: 7 jours • Maximum: 1460 jours (4 ans)
                        </p>
                      </div>
                      {votingPower > 0 && (
                        <div className="p-4 bg-primary/10 rounded-lg border border-primary/20">
                          <div className="flex items-center justify-between">
                            <span className="text-sm font-medium">Pouvoir de vote estimé</span>
                            <Badge variant="secondary" className="text-lg">
                              {votingPower.toFixed(2)} VP
                            </Badge>
                          </div>
                          <p className="text-xs text-muted-foreground mt-2">
                            Plus vous stakez longtemps, plus votre pouvoir de vote augmente (jusqu'à 4x)
                          </p>
                        </div>
                      )}
                      <Button
                        onClick={handleStake}
                        disabled={!account || isStaking || !stakeAmount || !stakeDuration}
                        className="w-full"
                      >
                        {isStaking ? "Staking en cours..." : "Staker"}
                      </Button>
                    </TabsContent>
                    <TabsContent value="unstake" className="space-y-4">
                      <div className="p-4 bg-muted/50 rounded-lg">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-sm text-muted-foreground">VGT Stakés</span>
                          <span className="font-medium">0 VGT</span>
                        </div>
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-sm text-muted-foreground">Date de déblocage</span>
                          <span className="font-medium">-</span>
                        </div>
                        <div className="flex items-center justify-between">
                          <span className="text-sm text-muted-foreground">Récompenses en attente</span>
                          <span className="font-medium text-green-500">0 ETH</span>
                        </div>
                      </div>
                      <Button
                        onClick={handleUnstake}
                        disabled={!account || isUnstaking}
                        className="w-full"
                        variant="outline"
                      >
                        {isUnstaking ? "Unstaking en cours..." : "Unstaker et réclamer les récompenses"}
                      </Button>
                      <p className="text-xs text-muted-foreground text-center">
                        Vous ne pouvez unstaker qu'après la période de lock
                      </p>
                    </TabsContent>
                  </Tabs>
                </CardContent>
              </Card>
            </div>

            {/* Info Sidebar */}
            <div className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle className="text-lg">Statistiques Globales</CardTitle>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Total Staké</span>
                    <span className="font-medium">0 VGT</span>
                  </div>
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Récompenses distribuées</span>
                    <span className="font-medium">0 ETH</span>
                  </div>
                  <div className="flex justify-between text-sm">
                    <span className="text-muted-foreground">Tokens brûlés</span>
                    <span className="font-medium">0 VGT</span>
                  </div>
                </CardContent>
              </Card>

              <Card className="border-primary/50 bg-primary/5">
                <CardHeader>
                  <CardTitle className="text-lg">Avantages du Staking</CardTitle>
                </CardHeader>
                <CardContent className="space-y-2 text-sm">
                  <div className="flex items-start gap-2">
                    <div className="h-1.5 w-1.5 rounded-full bg-primary mt-1.5" />
                    <span>Recevez une part des profits du protocole</span>
                  </div>
                  <div className="flex items-start gap-2">
                    <div className="h-1.5 w-1.5 rounded-full bg-primary mt-1.5" />
                    <span>Augmentez votre pouvoir de vote (jusqu'à 4x)</span>
                  </div>
                  <div className="flex items-start gap-2">
                    <div className="h-1.5 w-1.5 rounded-full bg-primary mt-1.5" />
                    <span>Participez à la gouvernance du protocole</span>
                  </div>
                </CardContent>
              </Card>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
