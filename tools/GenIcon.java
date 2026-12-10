import javax.imageio.ImageIO;
import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.File;

/**
 * 生成 PNG 桌面图标。HyperOS 桌面不渲染 vector XML launcher icon，必须用 PNG。
 * 用法：java GenIcon <output.png>
 */
public class GenIcon {
    public static void main(String[] args) throws Exception {
        int s = 192;
        BufferedImage img = new BufferedImage(s, s, BufferedImage.TYPE_INT_ARGB);
        Graphics2D g = img.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setColor(new Color(0x29, 0x62, 0xFF));
        g.fillRoundRect(0, 0, s, s, 44, 44);
        g.setColor(Color.WHITE);
        g.setStroke(new BasicStroke(13, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));
        g.drawOval(42, 42, 108, 108);
        g.drawLine(96, 96, 96, 54);
        g.drawLine(96, 96, 130, 112);
        g.dispose();
        ImageIO.write(img, "PNG", new File(args[0]));
    }
}
