package com.iotweb.servlet;

import java.io.IOException;

import com.iotweb.store.InMemoryReadingStore;

import jakarta.servlet.RequestDispatcher;
import jakarta.servlet.ServletConfig;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet(name = "DashboardServlet", urlPatterns = "/")
public class DashboardServlet extends HttpServlet {
  private transient InMemoryReadingStore store;

  @Override
  public void init(ServletConfig config) throws ServletException {
    super.init(config);
    Object shared = getServletContext().getAttribute("readingStore");
    if (shared instanceof InMemoryReadingStore) {
      store = (InMemoryReadingStore) shared;
    } else {
      store = new InMemoryReadingStore(500);
      getServletContext().setAttribute("readingStore", store);
    }
  }

  @Override
  protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException, ServletException {
    req.setAttribute("latest", store.getLatest());
    RequestDispatcher dispatcher = req.getRequestDispatcher("/WEB-INF/views/dashboard.jsp");
    dispatcher.forward(req, resp);
  }
}


